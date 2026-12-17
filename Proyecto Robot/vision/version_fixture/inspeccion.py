"""Inspeccion visual de la estacion 4 (Abel + P4).

Compara la pieza que P4 dejo en el fixture con la receta activa y decide
APROBADO / RECHAZADO / REPROCESO. Tambien devuelve la clase del accesorio
(CODO, UNION, TEE, TUBO) para el modo C.

Vision clasica (OpenCV): segmentacion del PVC blanco sobre fondo oscuro,
esqueleto de la silueta y conteo de extremos:
    2 extremos + silueta recta  -> UNION / TUBO / ensamble lineal (E1)
    2 extremos + silueta en L   -> CODO / ensamble en L (E2)
      (recta = llena mas del 75 % de su rectangulo minimo)
    3 extremos                  -> TEE / ensamble en T (E3)
El largo del esqueleto (en mm, con la escala de calibracion) distingue entre
accesorio suelto y ensamble con tubos, y detecta tubos faltantes.

Camara USB cenital que ve toda la celda: solo se analiza el recorte (ROI)
del fixture guardado en calibracion_camara.json.

Uso:
    python inspeccion.py --calibrar --camara 0 --ref-mm 100   (una vez, con la camara montada)
    python inspeccion.py --receta E1 --camara 0 --mostrar     (ver que detecta)
    python inspeccion.py --receta E1 --camara 0 --guardar     (lo que llama Node-RED)
    python inspeccion.py --receta E1 imagen.png               (probar con una foto)

Salida: una linea JSON con resultado, clase, bits para el IRC5 y medidas.
"""
import argparse
import json
import sys
import time
from pathlib import Path

import cv2
import numpy as np

CARPETA = Path(__file__).resolve().parent
ARCHIVO_CAL = CARPETA / "calibracion_camara.json"
CARPETA_CAPTURAS = CARPETA / "capturas"
RESOLUCION = (1920, 1080)    # se pide a la camara; usa la mas cercana que tenga
FOTOS_DESCARTE = 15          # primeras fotos para que se ajuste la exposicion

# ---- Calibracion [CALIBRAR con una regla o patron en el fixture] ----
MM_POR_PX = 0.5          # escala imagen -> fixture
UMBRAL_BLANCO = 170      # nivel de gris minimo del PVC
AREA_MIN_PX = 1500       # descarta ruido
PODA_PX = int(18 / MM_POR_PX)   # ramas del esqueleto mas cortas que ~ radio del accesorio

# ---- Largos esperados del esqueleto [mm] (medir con piezas reales) ----
LARGO_ACCESORIO_MAX = 90     # un accesorio suelto mide menos que esto
LARGO_TUBO_MIN = 120         # un tubo suelto mide mas que esto
LARGO_ENSAMBLE_MIN = {"E1": 200, "E2": 150, "E3": 260}

FORMA_RECETA = {"E1": "RECTA", "E2": "L", "E3": "T"}
RESULTADOS = {"INVALIDO": 0, "APROBADO": 1, "RECHAZADO": 2, "REPROCESO": 3}
CLASES = {"CODO": 0, "UNION": 1, "TEE": 2, "TUBO": 3}


def segmentar(img):
    gris = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY) if img.ndim == 3 else img
    gris = cv2.GaussianBlur(gris, (5, 5), 0)
    _, mascara = cv2.threshold(gris, UMBRAL_BLANCO, 255, cv2.THRESH_BINARY)
    mascara = cv2.morphologyEx(mascara, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
    n, etiquetas, stats, _ = cv2.connectedComponentsWithStats(mascara)
    if n <= 1:
        return None
    mayor = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
    if stats[mayor, cv2.CC_STAT_AREA] < AREA_MIN_PX:
        return None
    return np.where(etiquetas == mayor, 255, 0).astype(np.uint8)


def esqueleto(mascara):
    """Esqueleto conexo de la silueta, sin las ramas cortas de los bordes."""
    esq = cv2.ximgproc.thinning(mascara) if hasattr(cv2, "ximgproc") else adelgazar(mascara)
    return podar(esq, PODA_PX)


def podar(esq, n):
    """Quita n pixeles desde cada extremo: elimina las ramas espurias (mas
    cortas que n) y acorta n pixeles los brazos reales."""
    b = (esq > 0).astype(np.uint8)
    k = np.ones((3, 3), np.float32)
    for _ in range(n):
        vecinos = cv2.filter2D(b, -1, k, borderType=cv2.BORDER_CONSTANT) - b
        fin = (b == 1) & (vecinos <= 1)
        if not fin.any():
            break
        b[fin] = 0
    return b * 255


def adelgazar(img):
    """Adelgazamiento de Zhang-Suen (respaldo si no hay opencv-contrib)."""
    b = (img > 0).astype(np.uint8)
    cambio = True
    while cambio:
        cambio = False
        for paso in range(2):
            p = np.pad(b, 1)
            p2, p3, p4 = p[:-2, 1:-1], p[:-2, 2:], p[1:-1, 2:]
            p5, p6, p7 = p[2:, 2:], p[2:, 1:-1], p[2:, :-2]
            p8, p9 = p[1:-1, :-2], p[:-2, :-2]
            vec = [p2, p3, p4, p5, p6, p7, p8, p9, p2]
            nb = sum(vec[:8])
            trans = sum(((vec[i] == 0) & (vec[i + 1] == 1)).astype(int) for i in range(8))
            if paso == 0:
                c = (p2 * p4 * p6 == 0) & (p4 * p6 * p8 == 0)
            else:
                c = (p2 * p4 * p8 == 0) & (p2 * p6 * p8 == 0)
            borrar = (b == 1) & (nb >= 2) & (nb <= 6) & (trans == 1) & c
            if borrar.any():
                b[borrar] = 0
                cambio = True
    return b * 255


def extremos(esq):
    b = (esq > 0).astype(np.uint8)
    vecinos = cv2.filter2D(b, -1, np.ones((3, 3), np.float32)) - b
    return int(np.count_nonzero((b == 1) & (vecinos == 1)))


def medir(mascara):
    esq = esqueleto(mascara)
    n_ext = extremos(esq)
    # la poda acorto cada brazo PODA_PX: se suma de vuelta
    largo_mm = (cv2.countNonZero(esq) + n_ext * PODA_PX) * MM_POR_PX
    contorno = max(cv2.findContours(mascara, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)[0],
                   key=cv2.contourArea)
    area = cv2.contourArea(contorno)
    solidez = area / max(cv2.contourArea(cv2.convexHull(contorno)), 1)
    (cx, cy), (w, h), ang = cv2.minAreaRect(contorno)
    # una pieza recta llena casi todo su rectangulo minimo; una L no
    rectangularidad = area / max(w * h, 1)
    if n_ext >= 3:
        forma = "T"
    elif rectangularidad > 0.75:
        forma = "RECTA"
    else:
        forma = "L"
    return {
        "forma": forma,
        "extremos": n_ext,
        "largo_mm": round(largo_mm, 1),
        "solidez": round(solidez, 3),
        "rectangularidad": round(rectangularidad, 3),
        "centro_px": [round(cx, 1), round(cy, 1)],
        "angulo_deg": round(ang, 1),
    }, esq


def clasificar_accesorio(m):
    if m["forma"] == "T":
        return "TEE"
    if m["forma"] == "L":
        return "CODO"
    return "TUBO" if m["largo_mm"] >= LARGO_TUBO_MIN else "UNION"


def decidir(receta, m):
    """Devuelve (resultado, clase, motivo)."""
    clase = clasificar_accesorio(m)
    if receta == "C0":
        # Accesorio suelto: se rechaza si parece un ensamble o algo desconocido
        if m["forma"] != "RECTA" and m["largo_mm"] > LARGO_ACCESORIO_MAX:
            return "RECHAZADO", clase, "no es un accesorio suelto"
        return "APROBADO", clase, "accesorio clasificado"
    forma = FORMA_RECETA[receta]
    if m["forma"] != forma:
        return "RECHAZADO", clase, f"forma {m['forma']} distinta de la receta ({forma})"
    if m["largo_mm"] < LARGO_ENSAMBLE_MIN[receta]:
        return "REPROCESO", clase, "forma correcta pero faltan tramos o la insercion es incompleta"
    return "APROBADO", clase, "coincide con la receta"


def inspeccionar(img, receta):
    mascara = segmentar(img)
    if mascara is None:
        return {"resultado": "INVALIDO", "motivo": "no se detecto pieza", "bits_resultado": [0, 0],
                "bits_clase": [0, 0]}, None, None
    m, esq = medir(mascara)
    resultado, clase, motivo = decidir(receta, m)
    r, c = RESULTADOS[resultado], CLASES[clase]
    salida = {
        "receta": receta,
        "resultado": resultado,
        "clase": clase,
        "motivo": motivo,
        # bits en el orden [bit1, bit0] -> diVisB1/diVisB0 y diClsB1/diClsB0
        "bits_resultado": [r >> 1 & 1, r & 1],
        "bits_clase": [c >> 1 & 1, c & 1],
        **m,
    }
    return salida, mascara, esq


def cargar_calibracion():
    """Lee calibracion_camara.json (si existe) y ajusta escala y umbral."""
    global MM_POR_PX, UMBRAL_BLANCO, PODA_PX
    if not ARCHIVO_CAL.exists():
        return None
    cal = json.loads(ARCHIVO_CAL.read_text(encoding="utf-8"))
    MM_POR_PX = float(cal.get("mm_por_px", MM_POR_PX))
    UMBRAL_BLANCO = int(cal.get("umbral_blanco", UMBRAL_BLANCO))
    PODA_PX = int(18 / MM_POR_PX)
    return cal


def capturar(indice):
    """Foto de la camara USB (DirectShow en Windows: abre mas rapido)."""
    cam = cv2.VideoCapture(indice, cv2.CAP_DSHOW) if sys.platform == "win32" else cv2.VideoCapture(indice)
    if not cam.isOpened():
        cam = cv2.VideoCapture(indice)
    cam.set(cv2.CAP_PROP_FRAME_WIDTH, RESOLUCION[0])
    cam.set(cv2.CAP_PROP_FRAME_HEIGHT, RESOLUCION[1])
    img = None
    for _ in range(FOTOS_DESCARTE):
        ok, f = cam.read()
        if ok:
            img = f
    cam.release()
    return img


def recortar(img, cal):
    """Deja solo la zona del fixture (roi = [x, y, ancho, alto] en pixeles)."""
    if not cal or not cal.get("roi"):
        return img
    x, y, w, h = (int(v) for v in cal["roi"])
    return img[y:y + h, x:x + w]


def calibrar(img, ref_mm):
    """Seleccion con el mouse: 1) zona del fixture, 2) (opcional) un largo conocido."""
    print("1) Encierre el FIXTURE con el mouse y pulse ENTER (C cancela).")
    roi = cv2.selectROI("Calibracion E4 - fixture", img, showCrosshair=True)
    cv2.destroyAllWindows()
    if roi[2] == 0 or roi[3] == 0:
        sys.exit("Calibracion cancelada")
    cal = json.loads(ARCHIVO_CAL.read_text(encoding="utf-8")) if ARCHIVO_CAL.exists() else {}
    cal["roi"] = [int(v) for v in roi]
    cal["resolucion"] = [img.shape[1], img.shape[0]]
    if ref_mm:
        print(f"2) Dibuje un rectangulo cuyo ANCHO cubra exactamente {ref_mm} mm "
              "(regla o pieza conocida) y pulse ENTER.")
        ref = cv2.selectROI("Calibracion E4 - escala", img, showCrosshair=True)
        cv2.destroyAllWindows()
        if ref[2] > 0:
            cal["mm_por_px"] = round(ref_mm / ref[2], 4)
    cal.setdefault("umbral_blanco", UMBRAL_BLANCO)
    ARCHIVO_CAL.write_text(json.dumps(cal, indent=2), encoding="utf-8")
    print(f"Guardado en {ARCHIVO_CAL}:\n{json.dumps(cal, indent=2)}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("imagen", nargs="?", help="ruta de la imagen")
    ap.add_argument("--receta", choices=["C0", "E1", "E2", "E3"])
    ap.add_argument("--camara", type=int, help="indice de la camara USB (0, 1, ...)")
    ap.add_argument("--mostrar", action="store_true", help="ventana con mascara y esqueleto")
    ap.add_argument("--guardar", action="store_true", help="guarda la foto en ./capturas (bitacora)")
    ap.add_argument("--calibrar", action="store_true", help="marcar la zona del fixture y la escala")
    ap.add_argument("--ref-mm", type=float, help="largo conocido para la escala al calibrar")
    a = ap.parse_args()

    if a.camara is not None:
        img = capturar(a.camara)
        if img is None:
            sys.exit("No se pudo capturar de la camara")
    elif a.imagen:
        img = cv2.imread(a.imagen)
        if img is None:
            sys.exit(f"No se pudo leer {a.imagen}")
    else:
        sys.exit("Indique una imagen o --camara")

    if a.calibrar:
        calibrar(img, a.ref_mm)
        return
    if not a.receta:
        sys.exit("Falta --receta (C0, E1, E2 o E3)")

    cal = cargar_calibracion()
    calibrado = bool(cal and cal.get("roi"))
    zona = recortar(img, cal)
    if a.camara is not None and not calibrado:
        # la camara ve toda la celda: sin la zona del fixture analizaria cualquier cosa
        salida, mascara, esq = {"receta": a.receta, "resultado": "INVALIDO",
                                "motivo": "camara sin calibrar (python inspeccion.py --calibrar --camara 0)",
                                "bits_resultado": [0, 0], "bits_clase": [0, 0]}, None, None
    else:
        salida, mascara, esq = inspeccionar(zona, a.receta)
    salida["calibrado"] = calibrado

    if a.guardar:
        CARPETA_CAPTURAS.mkdir(exist_ok=True)
        nombre = f"{time.strftime('%Y%m%d_%H%M%S')}_{a.receta}_{salida['resultado']}.jpg"
        cv2.imwrite(str(CARPETA_CAPTURAS / nombre), zona)
        salida["foto"] = nombre

    print(json.dumps(salida, ensure_ascii=False))

    if a.mostrar:
        vista = zona.copy()
        if esq is not None:
            vista[esq > 0] = (0, 0, 255)
        cv2.putText(vista, f"{salida['resultado']} - {salida.get('clase', '')}", (10, 30),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.9, (0, 255, 0), 2)
        cv2.imshow("Inspeccion E4", vista)
        cv2.waitKey(0)


if __name__ == "__main__":
    main()
