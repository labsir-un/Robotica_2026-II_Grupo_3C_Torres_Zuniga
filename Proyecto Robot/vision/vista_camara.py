"""Vista en vivo de la camara de la Estacion 4 (para conectar y acomodar la camara).

Muestra la imagen con el rectangulo de la banda (ROI) y lo que detecta detectar_banda.py.
Usa Tkinter (la OpenCV instalada es 'headless' y no abre ventanas).
Al abrir usa la camara USB (indice 1) si existe; si no, la del PC (0) y cada
3 s revisa si se conecto la USB y cambia sola.
Botones: Cambiar camara, Guardar foto (Vision/capturas), Salir.
"""
import io
import threading
import time
import tkinter as tk
from pathlib import Path

import cv2
from PIL import Image, ImageTk

import detectar_banda as det

CARPETA = Path(__file__).resolve().parent
CAPTURAS = CARPETA / "capturas"


def abrir(indice):
    cap = cv2.VideoCapture(indice)
    if not cap.isOpened():
        cap.release()
        return None
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, 1920)
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 1080)
    ok, _ = cap.read()
    if not ok:
        cap.release()
        return None
    return cap


class App:
    def __init__(self, root):
        self.root = root
        root.title("Estacion 4 - Camara de vision")
        self.lbl = tk.Label(root, bg="black")
        self.lbl.pack(fill="both", expand=True)
        barra = tk.Frame(root)
        barra.pack(fill="x")
        self.estado = tk.Label(barra, text="Abriendo camara...", font=("Segoe UI", 12, "bold"), anchor="w")
        self.estado.pack(side="left", fill="x", expand=True, padx=8)
        tk.Button(barra, text="Cambiar camara", command=self.cambiar).pack(side="left", padx=4, pady=4)
        tk.Button(barra, text="Guardar foto", command=self.foto).pack(side="left", padx=4)
        tk.Button(barra, text="Salir", command=self.salir).pack(side="left", padx=4)
        root.protocol("WM_DELETE_WINDOW", self.salir)
        self.indice, self.cap = 1, abrir(1)
        if self.cap is None:
            self.indice, self.cap = 0, abrir(0)
        self.ultimo = None
        self.t_usb = time.time()
        self.loop()

    def cambiar(self):
        if self.cap is not None:
            self.cap.release()
        self.indice = (self.indice + 1) % 3
        self.cap = abrir(self.indice)

    def foto(self):
        if self.ultimo is not None:
            CAPTURAS.mkdir(exist_ok=True)
            nombre = CAPTURAS / time.strftime("foto_%Y%m%d_%H%M%S.jpg")
            cv2.imwrite(str(nombre), self.ultimo)
            self.estado.config(text=f"Foto guardada: {nombre.name}")

    def salir(self):
        if self.cap is not None:
            self.cap.release()
        self.root.destroy()

    def loop(self):
        img = None
        if self.cap is not None:
            ok, img = self.cap.read()
            if not ok:
                img = None
        if img is None:
            self.lbl.config(image="", text=f"Sin imagen de la camara {self.indice}.\nConecte la camara USB o pulse 'Cambiar camara'.",
                            fg="orange", font=("Segoe UI", 16, "bold"))
            self.estado.config(text=f"Camara {self.indice}: sin imagen")
        else:
            self.ultimo = img
            info, masks = det.detectar(img)
            vista = det.dibujar(img, info, masks)
            alto, ancho = img.shape[:2]
            w = max(self.lbl.winfo_width(), 640)
            h = max(self.lbl.winfo_height(), 360)
            esc = min(w / ancho, h / alto)
            vista = cv2.resize(vista, (int(ancho * esc), int(alto * esc)))
            foto = ImageTk.PhotoImage(Image.fromarray(cv2.cvtColor(vista, cv2.COLOR_BGR2RGB)))
            self.lbl.config(image=foto, text="")
            self.lbl.image = foto
            self.estado.config(text=f"Camara {self.indice}  {ancho}x{alto}   Detecta: {info['pieza']}")
        if self.indice == 0 and time.time() - self.t_usb > 3:
            self.t_usb = time.time()
            nueva = abrir(1)
            if nueva is not None:
                if self.cap is not None:
                    self.cap.release()
                self.indice, self.cap = 1, nueva
        self.root.after(40, self.loop)


if __name__ == "__main__":
    root = tk.Tk()
    root.geometry("1280x780")
    App(root)
    root.mainloop()
