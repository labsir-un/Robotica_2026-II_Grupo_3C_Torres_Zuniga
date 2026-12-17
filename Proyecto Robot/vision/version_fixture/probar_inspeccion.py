"""Genera imagenes sinteticas (PVC blanco sobre fondo oscuro) y verifica que
inspeccion.py tome la decision esperada en cada caso.

Uso:  python probar_inspeccion.py      -> crea ./muestras y muestra la tabla
Sirve como prueba de regresion mientras se consiguen fotos reales; con fotos
reales se deben recalibrar MM_POR_PX, UMBRAL_BLANCO y los largos esperados.
"""
from pathlib import Path

import cv2
import numpy as np

from inspeccion import MM_POR_PX, inspeccionar

MUESTRAS = Path(__file__).resolve().parent / "muestras"
D_TUBO, D_ACC = 21, 27   # mm


def lienzo():
    img = np.full((600, 800, 3), 40, np.uint8)
    ruido = np.random.default_rng(0).normal(0, 6, img.shape)
    return np.clip(img + ruido, 0, 255).astype(np.uint8)


def tramo(img, p0, p1, d_mm):
    a = lambda p: (int(400 + p[0] / MM_POR_PX), int(300 - p[1] / MM_POR_PX))
    cv2.line(img, a(p0), a(p1), (235, 235, 235), int(d_mm / MM_POR_PX))


def dibujar(tramos):
    img = lienzo()
    for p0, p1, d in tramos:
        tramo(img, p0, p1, d)
    return img


# (nombre, receta, tramos, resultado esperado, clase esperada o None)
CASOS = [
    ("c0_codo", "C0", [((-30, 0), (0, 0), D_ACC), ((0, 0), (0, 30), D_ACC)], "APROBADO", "CODO"),
    ("c0_union", "C0", [((-30, 0), (30, 0), D_ACC)], "APROBADO", "UNION"),
    ("c0_tee", "C0", [((-30, 0), (30, 0), D_ACC), ((0, 0), (0, 30), D_ACC)], "APROBADO", "TEE"),
    ("c0_tubo", "C0", [((-80, 0), (80, 0), D_TUBO)], "APROBADO", "TUBO"),
    ("e1_ok", "E1", [((-110, 0), (110, 0), D_TUBO), ((-30, 0), (30, 0), D_ACC)], "APROBADO", None),
    ("e1_falta_tubo", "E1", [((-30, 0), (110, 0), D_TUBO), ((-30, 0), (30, 0), D_ACC)], "REPROCESO", None),
    ("e2_ok", "E2", [((-110, 0), (0, 0), D_TUBO), ((0, 0), (0, 110), D_TUBO),
                     ((-30, 0), (0, 0), D_ACC), ((0, 0), (0, 30), D_ACC)], "APROBADO", None),
    ("e2_recibe_recto", "E2", [((-110, 0), (110, 0), D_TUBO)], "RECHAZADO", None),
    ("e3_ok", "E3", [((-110, 0), (110, 0), D_TUBO), ((0, 0), (0, 110), D_TUBO),
                     ((-30, 0), (30, 0), D_ACC), ((0, 0), (0, 30), D_ACC)], "APROBADO", None),
    ("vacio", "E1", [], "INVALIDO", None),
]


def main():
    MUESTRAS.mkdir(exist_ok=True)
    fallos = 0
    print(f"{'caso':18} {'receta':6} {'esperado':10} {'obtenido':10} {'clase':6} extremos  largo_mm")
    for nombre, receta, tramos, res_esp, clase_esp in CASOS:
        img = dibujar(tramos)
        cv2.imwrite(str(MUESTRAS / f"{nombre}.png"), img)
        s, _, _ = inspeccionar(img, receta)
        ok = s["resultado"] == res_esp and (clase_esp is None or s.get("clase") == clase_esp)
        fallos += not ok
        print(f"{nombre:18} {receta:6} {res_esp:10} {s['resultado']:10} {s.get('clase', '-'):6} "
              f"{s.get('extremos', '-'):>8}  {s.get('largo_mm', '-'):>8}  {'OK' if ok else 'FALLA'}")
    print(f"\n{len(CASOS) - fallos}/{len(CASOS)} casos correctos")
    raise SystemExit(1 if fallos else 0)


if __name__ == "__main__":
    main()
