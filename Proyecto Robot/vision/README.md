# Visión – Estación 4 (cámara cenital sobre la banda)

Requisitos: Python 3.10+, `pip install opencv-python numpy`. Para el puente: RobotStudio instalado (PC SDK de ABB) y PowerShell de 32 bits.

| Archivo | Uso |
|---|---|
| `detectar_banda.py` | Detecta la pieza en la banda y devuelve el código (0–11) |
| `vision_servidor.py` | Mantiene la cámara abierta; responde a `foto` con un JSON |
| `puente_vision.ps1` | Handshake con Abel: `VIS_SOLICITA` → foto → `VIS_B0..CLS_B1` + `VIS_OK` |
| `Iniciar_puente_vision.bat` | Arranca el puente contra IRC5_ABEL con la cámara 1 |
| `vista_camara.py` | Vista en vivo para ubicar la cámara (no usar a la vez que el puente) |
| `version_fixture/` | Primera versión: inspección sobre el fixture (ya no se usa) |

```bash
python detectar_banda.py foto1.jpg foto2.jpg --mostrar   # guarda *_det.jpg en pruebas_banda/
python detectar_banda.py --camara 1                      # una captura en vivo
```

Salida (una línea JSON por imagen):

```json
{"roi": [600, 281, 1536, 436], "blancos": 1, "tubos": 3, "accesorio": "TEE", "pieza": "E3", "codigo": 7}
```

Códigos: NADA 0, UNION 1, CODO 2, TEE 3, TUBO 4, E1 5, E2 6, E3 7, E1_INC 8, E2_INC 9, E3_INC 10, VARIAS 11.
La región de la banda (`ROI`) y los umbrales de color se ajustan al inicio de `detectar_banda.py`.
