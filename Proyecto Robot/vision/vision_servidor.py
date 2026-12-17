"""Servidor de vision para el puente con Abel.

Mantiene la camara abierta y por cada linea "foto" que recibe en stdin toma una
imagen nueva, detecta la pieza con detectar_banda.py y responde una linea JSON
en stdout: {"pieza": "TEE", "codigo": 3, ...}. Guarda cada foto en capturas/.

Uso:  python vision_servidor.py --camara 1
      python vision_servidor.py --carpeta fotos   (prueba sin camara: usa fotos en rotacion)
Al arrancar imprime {"listo": true, ...} cuando la camara ya da imagen.
"""
import argparse
import json
import sys
import time
from pathlib import Path

import cv2

import detectar_banda as det

CARPETA = Path(__file__).resolve().parent
CAPTURAS = CARPETA / "capturas"


def responder(d):
    sys.stdout.write(json.dumps(d, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--camara", type=int, default=1)
    ap.add_argument("--carpeta", help="carpeta con fotos para probar sin camara")
    ap.add_argument("--no-guardar", action="store_true")
    a = ap.parse_args()

    fotos, k, cap = [], 0, None
    if a.carpeta:
        fotos = sorted(p for p in Path(a.carpeta).iterdir() if p.suffix.lower() in (".jpg", ".jpeg", ".png"))
        responder({"listo": True, "fuente": f"{len(fotos)} fotos de {a.carpeta}"})
    else:
        cap = cv2.VideoCapture(a.camara)
        cap.set(cv2.CAP_PROP_FRAME_WIDTH, 1920)
        cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 1080)
        ok = False
        for _ in range(15):                       # que ajuste la exposicion
            ok, img = cap.read()
        if not ok:
            responder({"listo": False, "error": f"no abre la camara {a.camara}"})
            return
        responder({"listo": True, "fuente": f"camara {a.camara} {img.shape[1]}x{img.shape[0]}"})

    CAPTURAS.mkdir(exist_ok=True)
    for linea in sys.stdin:
        orden = linea.strip().lower()
        if orden in ("salir", "exit", "q"):
            break
        if orden != "foto":
            continue
        t0 = time.time()
        if fotos:
            img = cv2.imread(str(fotos[k % len(fotos)]))
            origen = fotos[k % len(fotos)].name
            k += 1
        else:
            for _ in range(4):                    # vaciar el buffer: foto actual, no vieja
                cap.grab()
            ok, img = cap.read()
            origen = "camara"
            if not ok:
                responder({"pieza": "NADA", "codigo": 0, "error": "camara sin imagen"})
                continue
        info, masks = det.detectar(img)
        info["origen"] = origen
        info["ms"] = int((time.time() - t0) * 1000)
        if not a.no_guardar:
            nombre = CAPTURAS / time.strftime(f"%Y%m%d_%H%M%S_{info['pieza']}.jpg")
            cv2.imwrite(str(nombre), det.dibujar(img, info, masks))
            (CAPTURAS / "sin_marcas").mkdir(exist_ok=True)
            cv2.imwrite(str(CAPTURAS / "sin_marcas" / nombre.name), img)   # foto limpia para re-probar
            info["foto"] = nombre.name
        responder(info)

    if cap is not None:
        cap.release()


if __name__ == "__main__":
    main()
