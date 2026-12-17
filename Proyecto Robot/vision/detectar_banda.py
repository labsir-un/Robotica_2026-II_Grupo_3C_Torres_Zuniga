"""Deteccion simple de piezas PVC sobre la banda (camara cenital, Estacion 4).

Solo DETECTA que pieza hay; la clasificacion (a que caja va) la hace Abel.
  - Accesorios blancos: UNION, CODO, TEE  (forma de la silueta)
  - Tubos verde azulado: TUBO
  - Ensamble: tubos + accesorio juntos -> E1 (lineal), E2 (L), E3 (T)

Uso:
  python detectar_banda.py foto.jpg [foto2.jpg ...] --mostrar     (prueba con fotos)
  python detectar_banda.py --camara 0                             (una captura)
Salida: una linea JSON por imagen: {"pieza": "TEE", "codigo": 2, ...}
"""
import argparse
import json
import sys
from pathlib import Path

import cv2
import numpy as np

CARPETA = Path(__file__).resolve().parent

# ---- Region de la banda en la imagen (fraccion del ancho/alto) [AJUSTAR] ----
# Medido en las fotos del 16/12/2026 (1600x900): superficie negra x 500-1280, y 235-363
# (sin el borde con sensores ni la pared blanca de la derecha)
ROI = (0.3125, 0.261, 0.80, 0.404)   # x0, y0, x1, y1

# ---- Colores (HSV de OpenCV: H 0-179) ----
BLANCO_S_MAX, BLANCO_V_MIN = 60, 170        # PVC blanco: poco saturado y claro
VERDE_H = (75, 100)                         # tubo verde azulado
VERDE_S_MIN, VERDE_V_MIN = 80, 80
AREA_MIN = 150                               # px, descarta ruido
BORDE_PX = 7                                 # franja superior/inferior del ROI que se ignora

# Codigo de 4 bits que recibe Abel (VIS_B0, VIS_B1, CLS_B0, CLS_B1)
PIEZAS = {"NADA": 0, "UNION": 1, "CODO": 2, "TEE": 3, "TUBO": 4,
          "E1": 5, "E2": 6, "E3": 7,                       # ensambles completos
          "E1_INC": 8, "E2_INC": 9, "E3_INC": 10,          # ensambles con tubos faltantes
          "VARIAS": 11}                                    # varias piezas sueltas / combinacion rara
TUBOS_ENSAMBLE = {"E1": 2, "E2": 2, "E3": 3}               # tubos de un ensamble completo


def mascaras(roi):
    hsv = cv2.cvtColor(roi, cv2.COLOR_BGR2HSV)
    blanco = cv2.inRange(hsv, (0, 0, BLANCO_V_MIN), (179, BLANCO_S_MAX, 255))
    verde = cv2.inRange(hsv, (VERDE_H[0], VERDE_S_MIN, VERDE_V_MIN), (VERDE_H[1], 255, 255))
    k = np.ones((3, 3), np.uint8)
    blanco = cv2.morphologyEx(blanco, cv2.MORPH_OPEN, k)
    verde = cv2.morphologyEx(verde, cv2.MORPH_OPEN, k)
    for m in (blanco, verde):          # bordes de la banda brillan: se borra una franja fina
        m[:BORDE_PX, :] = 0
        m[-BORDE_PX:, :] = 0
    return blanco, verde


def contornos(mask):
    """Contornos de tamano util que no tocan el borde del ROI (borde = algo fuera de la banda)."""
    h, w = mask.shape[:2]
    cs, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    out = []
    for c in cs:
        x, y, cw, ch = cv2.boundingRect(c)
        if cv2.contourArea(c) >= AREA_MIN and x > 1 and y > 1 and x + cw < w - 1 and y + ch < h - 1:
            out.append(c)
    return out


def mayor_contorno(mask):
    cs = contornos(mask)
    return max(cs, key=cv2.contourArea) if cs else None


def forma_blanca(c, dia_tubo=None):
    """UNION / CODO / TEE mirando el blanco con el tubo verde como regla.
    El tubo verde tiene siempre el mismo diametro, asi que el tamano del accesorio
    medido en "diametros de tubo" no depende de la distancia ni del zoom.
    Medido en 39 fotos reales (largo del rectangulo minimo / diametro del tubo):
        UNION 1.57-1.92 (y ancho 1.18-1.25)   CODO 2.06-2.33   TEE 2.57-3.20
    Sin tubo al lado (accesorio suelto) se usan las muescas de la silueta:
        UNION 0 muescas, CODO 1 profunda, TEE 2 profundas parecidas."""
    area = cv2.contourArea(c)
    (_, _), (w, h), _ = cv2.minAreaRect(c)
    largo, ancho = max(w, h), min(w, h)
    prof_min = max(5.0, 0.15 * np.sqrt(area))
    hull = cv2.convexHull(c, returnPoints=False)
    defs = cv2.convexityDefects(c, hull) if len(hull) > 3 else None
    prof = sorted((defs.reshape(-1, 4)[:, 3] / 256.0).tolist(), reverse=True) if defs is not None else []
    p1 = prof[0] if prof else 0.0
    p2 = prof[1] if len(prof) > 1 else 0.0
    muescas = int(p1 > prof_min) + int(p2 > prof_min and p2 >= 0.6 * p1)
    medidas = {"area": int(area), "largo": round(largo, 1), "ancho": round(ancho, 1),
               "muescas": muescas, "p1": round(p1, 1), "p2": round(p2, 1)}
    if dia_tubo:
        L, A = largo / dia_tubo, ancho / dia_tubo
        medidas["largo_d"], medidas["ancho_d"] = round(L, 2), round(A, 2)
        if A < 1.6 and muescas == 0:
            return "UNION", medidas
        if L >= 2.45:
            return "TEE", medidas
        if L >= 1.98 or muescas >= 1:
            return "CODO", medidas
        return "UNION", medidas
    if muescas == 0:
        return "UNION", medidas
    return ("TEE" if muescas >= 2 else "CODO"), medidas


def diametro_tubo(verdes):
    """Ancho (diametro) del tubo verde mas grande, en px."""
    if not verdes:
        return None
    c = max(verdes, key=cv2.contourArea)
    (_, _), (w, h), _ = cv2.minAreaRect(c)
    return min(w, h)


def tubos_conectados(c_blanco, verdes, forma):
    """Separa los tubos verdes que TOCAN el accesorio blanco de los sueltos."""
    mb = np.zeros(forma, np.uint8)
    cv2.drawContours(mb, [c_blanco], -1, 255, -1)
    mb = cv2.dilate(mb, np.ones((9, 9), np.uint8))           # tolera la sombra/borde entre blanco y verde
    pegados, sueltos = [], []
    for v in verdes:
        mv = np.zeros(forma, np.uint8)
        cv2.drawContours(mv, [v], -1, 255, -1)
        (pegados if cv2.countNonZero(cv2.bitwise_and(mb, mv)) > 0 else sueltos).append(v)
    return pegados, sueltos


def detectar(img):
    H, W = img.shape[:2]
    x0, y0, x1, y1 = int(ROI[0] * W), int(ROI[1] * H), int(ROI[2] * W), int(ROI[3] * H)
    roi = img[y0:y1, x0:x1]
    blanco, verde = mascaras(roi)
    blancos, verdes = contornos(blanco), contornos(verde)
    info = {"roi": [x0, y0, x1, y1], "blancos": len(blancos), "tubos": len(verdes)}

    if not blancos and not verdes:
        pieza = "NADA"
    elif len(blancos) > 1:
        pieza = "VARIAS"                    # mas de un accesorio: no es una receta valida
    elif not blancos:
        pieza = "TUBO" if len(verdes) == 1 else "VARIAS"
    else:
        dia = diametro_tubo(verdes)
        pegados, sueltos = tubos_conectados(blancos[0], verdes, blanco.shape)
        # un tubo suelto grande (mas de 3 diametros) es otra pieza en la banda
        grandes = [s for s in sueltos if dia and max(cv2.minAreaRect(s)[1]) > 3 * dia]
        acc, med = forma_blanca(blancos[0], dia)
        info["accesorio"] = acc
        info["tubos"] = len(pegados)
        info["tubos_sueltos"] = len(sueltos)
        info.update(med)
        if grandes:
            pieza = "VARIAS"
        elif not pegados:
            pieza = acc                     # accesorio suelto
        else:
            if len(pegados) >= 3:           # 3 tubos conectados solo puede ser una TEE
                acc = info["accesorio"] = "TEE"
            ens = {"UNION": "E1", "CODO": "E2", "TEE": "E3"}[acc]
            pieza = ens if len(pegados) >= TUBOS_ENSAMBLE[ens] else ens + "_INC"
    info["pieza"] = pieza
    info["codigo"] = PIEZAS[pieza]
    return info, (blanco, verde)

def dibujar(img, info, masks):
    x0, y0, x1, y1 = info["roi"]
    out = img.copy()
    cv2.rectangle(out, (x0, y0), (x1, y1), (0, 255, 255), 2)
    for m, col in zip(masks, ((0, 0, 255), (255, 0, 0))):
        cs = [c + (x0, y0) for c in contornos(m)]
        cv2.drawContours(out, cs, -1, col, 2)
    cv2.putText(out, info["pieza"], (x0, max(y0 - 10, 30)), cv2.FONT_HERSHEY_SIMPLEX, 1.4, (0, 255, 0), 3)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("imagenes", nargs="*")
    ap.add_argument("--camara", type=int)
    ap.add_argument("--mostrar", action="store_true", help="guarda *_det.jpg con lo detectado")
    a = ap.parse_args()

    fuentes = []
    if a.camara is not None:
        cap = cv2.VideoCapture(a.camara, cv2.CAP_DSHOW)
        for _ in range(10):
            ok, img = cap.read()
        cap.release()
        if not ok:
            print(json.dumps({"pieza": "NADA", "codigo": 0, "error": "camara no abre"}))
            return
        fuentes.append(("camara", img))
    for p in a.imagenes:
        img = cv2.imread(p)
        if img is None:
            print(json.dumps({"archivo": p, "error": "no se pudo leer"}))
            continue
        fuentes.append((p, img))

    for nombre, img in fuentes:
        info, masks = detectar(img)
        info["archivo"] = Path(nombre).name
        print(json.dumps(info, ensure_ascii=False))
        if a.mostrar:
            salida = CARPETA / "pruebas_banda"
            salida.mkdir(exist_ok=True)
            cv2.imwrite(str(salida / (Path(nombre).stem + "_det.jpg")), dibujar(img, info, masks))


if __name__ == "__main__":
    main()
