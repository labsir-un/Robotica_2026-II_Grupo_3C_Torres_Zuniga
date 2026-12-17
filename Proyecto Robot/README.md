<div align="center">

<picture>
  <source srcset="https://imgur.com/5bYAzsb.png" media="(prefers-color-scheme: dark)">
  <source srcset="https://imgur.com/Os03JoE.png" media="(prefers-color-scheme: light)">
  <img src="https://imgur.com/Os03JoE.png" alt="Escudo Universidad Nacional de Colombia" width="320px">
</picture>

# Proyecto Final - Estación 4: Inspección y entrega de producto con ABB IRB 140 "Abel"

## Grupo 3c y 

<p>
  <img alt="Universidad Nacional de Colombia" src="https://img.shields.io/badge/Universidad%20Nacional%20de%20Colombia-Bogot%C3%A1-2c3e50">
  <img alt="Semestre" src="https://img.shields.io/badge/Semestre-2026--II-009879">
  <img alt="Curso" src="https://img.shields.io/badge/Curso-Rob%C3%B3tica-6f42c1">
  <img alt="RobotWare" src="https://img.shields.io/badge/RobotWare-5.15-e30613">
  <img alt="Estado" src="https://img.shields.io/badge/Estado-Editable-1f883d">
</p>

</div>

<div align="justify">

## 👥 Integrantes del grupo

| Integrante | Correo | GitHub |
|---|---|---|
| Sebastian Zuñiga Ramos | jzunigar@unal.edu.co | [@jzunigar](https://github.com/usuario) |
| Daniel Alejandro Torres Sanabria | datorressa@unal.edu.co | [@usuario](https://github.com/usuario) |
| Sharon Michel Lobo Vergara | slobo@unal.edu.co | [@usuario](https://github.com/usuario) |
| Fabian Stiven Abreo Cubides | fabreo@unal.edu.co | [@usuario](https://github.com/usuario) |

## 🎯 Objetivos

- Implementar la **Estación 4** de la línea del proyecto final: el robot ABB IRB 140 "Abel" recibe la pieza de PVC en la banda transportadora, la inspecciona por visión y la deposita en la caja que le corresponde (**APROBADO**, **RECHAZADO** o **REPROCESO**).
- Detectar con una cámara cenital y visión por computador qué hay en la banda: accesorio suelto (unión, codo, tee), tubo, ensamble completo (E1, E2, E3), ensamble incompleto o varias piezas.
- Dejar la decisión de la caja en el robot: la visión solo detecta la pieza y Abel la clasifica según la receta elegida en la HMI (C0, E1, E2 o E3).
- Programar la estación como una máquina de estados (IDLE, READY, RUN, WAIT, FAULT, DONE) con manejo de fallas, STOP inmediato, contadores y registro de ciclos en el controlador.
- Construir una HMI de operación en el FlexPendant (ScreenMaker) para el robot real con RobotWare 5.15, y una versión con Node-RED por IoT Gateway / OPC UA para la simulación en RobotWare 6.
- Equipos empleados: robot ABB IRB 140 con controlador IRC5 (RobotWare 5.15, módulo DSQC 652), pinza neumática paralela con mordazas en V para PVC ½", banda transportadora bidireccional, cámara USB Logitech C920 y PC con RobotStudio.

## 🧰 Recursos utilizados

- **Robot / simulador:** ABB IRB 140 "Abel" (IRC5_ABEL, RobotWare 5.15, opciones 616-1 PC Interface y 617-1 FlexPendant Interface); sistema virtual `Abel_RW515` en RobotStudio con las mismas opciones; banda transportadora del Lab 1.
- **Software:** RobotStudio 2025 (estación, simulación y ScreenMaker), ABB Legacy FlexPendant SDK 5.15, Python 3.12 con OpenCV y NumPy (visión), PowerShell con el PC SDK de ABB (puente cámara ↔ robot), Node-RED + ABB IoT Gateway (versión RW 6).
- **Lenguaje / entorno:** RAPID (IRC5 real y virtual), Python, C# (pantalla ScreenMaker) y PowerShell.
- **Evidencias adjuntas:**

| Carpeta | Contenido |
|---|---|
| [`rapid/robot_real_rw515/`](rapid/robot_real_rw515/) | Programa final en un solo módulo (`MOD_Abel_Main.mod`) para IRC5_ABEL (RW 5.15) |
| [`rapid/simulacion_rw6/`](rapid/simulacion_rw6/) | Primera versión en tres módulos para el controlador virtual RW 6 (con fixture y Node-RED) |
| [`config/`](config/) | Señales virtuales del robot real (`EIO_Abel_RW5_real.cfg`) y de la simulación |
| [`hmi/HMI_Abel/`](hmi/HMI_Abel/) | Proyecto ScreenMaker de la HMI del FlexPendant, el generador y la app compilada |
| [`vision/`](vision/) | Detección de piezas en la banda, servidor de cámara y puente con el robot |
| [`nodered/`](nodered/) | Flujo del dashboard IoT (versión RW 6) |
| [`robotstudio/`](robotstudio/) | Estación de RobotStudio (Pack and Go, `.rspag`) |
| [`cad/`](cad/) | Modelos de la pinza, las piezas de PVC, el fixture y las cajas |
| [`docs/`](docs/) | Guías paso a paso: simulación, HMI en RW 5.15 y carga al robot real |
| [`media/`](media/) | Capturas de la visión, fotos y videos |
| [`guia/`](guia/) | Guía del proyecto final |

## 📝 Desarrollo

La estación 4 es la última de la línea: recibe el producto, lo inspecciona y lo entrega. La pieza llega a la banda por el extremo del motor; la cámara cenital ve la banda, el PC le dice a Abel qué pieza hay y Abel la toma con la pinza y la deja en una de las tres cajas.

| Receta | Producto esperado | APROBADO | REPROCESO | RECHAZADO |
|---|---|---|---|---|
| **C0** | Accesorio o tubo suelto | UNIÓN, CODO, TEE o TUBO | — | Cualquier otra cosa |
| **E1** | Tubo + unión + tubo (lineal) | E1 completo | E1 con tubo faltante | Cualquier otra cosa |
| **E2** | Tubo + codo + tubo (en L) | E2 completo | E2 con tubo faltante | Cualquier otra cosa |
| **E3** | Tubos + tee (en T) | E3 completo | E3 con tubo faltante | Cualquier otra cosa |

<p align="center">
  <img src="media/img/celda_general.jpeg" alt="Vista general de la celda de la estación 4" width="700px">
</p>

### 1. Preparación

#### Herramienta: pinza para PVC

La herramienta es una pinza paralela neumática con mordazas en V para tubo de ½". El modelo (base y dos dedos) está en [`cad/pinza/`](cad/pinza/) y se montó en RobotStudio con un soporte inclinado 30° para que la muñeca no quede en singularidad al trabajar sobre la banda. La electroválvula se acciona con `DO_04` de la DSQC 652 (1 = cerrar).

```rapid
PERS tooldata tPinzaPVC := [TRUE, [[0, 57.5, 148.82], [0.965926, -0.258819, 0, 0]],
                            [0.6, [0, 15, 75], [1, 0, 0, 0], 0, 0, 0]];
PERS loaddata loadPVC := [0.15, [0, 0, 20], [1, 0, 0, 0], 0, 0, 0];
```

El cuaternión `[0.966, −0.259, 0, 0]` es la rotación de 30° del soporte; la masa de la pinza es 0.25 kg. Al cerrar se activa `GripLoad loadPVC` y al abrir `GripLoad load0`.

<p align="center">
  <img src="media/img/pinza_montada.png" alt="Pinza montada en el flange del IRB 140" width="45%">
  <img src="media/img/plano_pinza.png" alt="Plano de la pinza" width="45%">
</p>

#### Celda y workobjects

| Elemento | Ubicación |
|---|---|
| Robot ABB IRB 140 "Abel" | Origen (0, 0). Alcance máximo 810 mm |
| Banda transportadora (`wobjBanda`) | Marco del Lab 1: (688.16, −44.98, 162.20) mm, girado 90° en Z |
| Punto de agarre (`pAgarreBanda`) | Grabado en el robot real, dentro de `wobjBanda` |
| Cajas 1, 2 y 3 (`pCaja1..3`) | APROBADO, RECHAZADO y REPROCESO, grabadas en el robot real |
| Cámara USB (Logitech C920) | Cenital, sobre la banda, conectada al PC |
| PC (visión + puente) | Red del laboratorio, 192.168.0.x; IRC5_ABEL en 192.168.0.102 |

- `jHomeAbel = [0, −30, 30, 0, 90, 0]` deja el robot fuera de la banda y por encima de las cajas.
- `jSobreContenedores = [−70, −30, 30, 0, 90, 0]` es una postura intermedia para que el `MoveJ` hacia las cajas no se eche hacia atrás por encima del robot.
- Zona compartida: mientras `bAbelEnBanda = TRUE` la banda no se puede mover.

<p align="center">
  <img src="media/img/plano_planta.png" alt="Plano de planta de la celda" width="700px">
</p>

<p align="center">
  <img src="media/img/camara_montaje.png" alt="Montaje de la cámara cenital sobre la banda" width="45%">
  <img src="media/img/cajas.png" alt="Cajas de APROBADO, RECHAZADO y REPROCESO" width="45%">
</p>

#### Señales

En Abel las entradas y salidas `DI_01..06` / `DO_01..06` son físicas (DSQC 652). La HMI y la visión usan señales **virtuales** propias, definidas en [`config/EIO_Abel_RW5_real.cfg`](config/EIO_Abel_RW5_real.cfg). El programa usa nombres lógicos y los asocia con `AliasIO` en `ConfigurarIO`.

| Señal | Tipo | Función |
|---|---|---|
| `HMI_START` / `HMI_STOP` / `HMI_RESET` / `HMI_HOME` | DI virtual | Órdenes de la HMI |
| `HMI_REC0`, `HMI_REC1` | DI virtual | Receta (00 = C0, 01 = E1, 10 = E2, 11 = E3) |
| `VIS_OK` | DI virtual | Resultado de visión disponible |
| `VIS_B0`, `VIS_B1`, `CLS_B0`, `CLS_B1` | DI virtual | Código de 4 bits de la pieza detectada |
| `VIS_SOLICITA` | DO virtual | Abel pide una foto |
| `HMI_EST0..2` | DO virtual | Estado de la estación (3 bits) hacia la HMI |
| `HMI_PINZA`, `HMI_CICLO`, `HMI_FALLA` | DO virtual | Pinza, pulso de ciclo terminado y falla |
| `E3_SOLICITA`, `E4_LIBRE`, `E4_ACUSE`, `PZA_FIXTURE` | Virtual | Protocolo de transferencia con la estación 3 |
| `DO_04` | DO física | Electroválvula de la pinza |
| `FWD_Conveyor` / `BWD_Conveyor` | DO física | Banda adelante / atrás (lógica del Lab 1) |

### 2. Implementación

#### Visión: detectar, no clasificar

La visión ([`vision/detectar_banda.py`](vision/detectar_banda.py)) trabaja sobre una región fija de la banda y separa por color en HSV:

- **PVC blanco** (accesorios): saturación < 60 y valor > 170.
- **Tubo verde azulado**: tono 75–100.

Con eso decide qué hay en la banda:

1. Ningún objeto → `NADA`. Más de un accesorio, o un tubo suelto largo junto a otra pieza → `VARIAS`.
2. Solo un tubo → `TUBO`.
3. El accesorio blanco se mide **en diámetros de tubo** (el tubo siempre tiene el mismo diámetro, así la medida no depende de la distancia ni del zoom): UNIÓN 1.57–1.92, CODO 2.06–2.33, TEE 2.57–3.20 → corte en 2.45. Sin tubo al lado se usan las muescas de la silueta (unión 0, codo 1, tee 2).
4. Solo cuentan los tubos que **tocan** el accesorio. Unión → E1, codo → E2, tee → E3; si faltan tubos (2, 2 y 3 respectivamente) es `E1_INC`, `E2_INC` o `E3_INC`.

| Código | Pieza | Código | Pieza | Código | Pieza |
|---|---|---|---|---|---|
| 0 | NADA | 4 | TUBO | 8 | E1_INC |
| 1 | UNION | 5 | E1 | 9 | E2_INC |
| 2 | CODO | 6 | E2 | 10 | E3_INC |
| 3 | TEE | 7 | E3 | 11 | VARIAS |

El código va al robot en 4 bits (`VIS_B0`, `VIS_B1`, `CLS_B0`, `CLS_B1`).

#### Puente cámara ↔ robot

Como Abel tiene RobotWare 5.15, el ABB IoT Gateway (solo RW 6/7) no sirve con el robot real. El enlace se hace con el **PC SDK** de ABB (opción 616-1 PC Interface):

- [`vision/vision_servidor.py`](vision/vision_servidor.py) mantiene la cámara abierta y responde a la orden `foto` con un JSON.
- [`vision/puente_vision.ps1`](vision/puente_vision.ps1) (PowerShell de 32 bits) se conecta solo a IRC5_ABEL, espera `VIS_SOLICITA = 1`, pide la foto, escribe los 4 bits y pone `VIS_OK = 1`. Cuando Abel baja `VIS_SOLICITA`, baja `VIS_OK`.
- Se arranca con [`vision/Iniciar_puente_vision.bat`](vision/Iniciar_puente_vision.bat). En el robot hay que poner `bSimVision := FALSE`.

```mermaid
sequenceDiagram
    participant A as Abel (RAPID)
    participant P as Puente (PC SDK)
    participant V as Visión (Python)
    A->>P: VIS_SOLICITA = 1
    P->>V: "foto"
    V-->>P: {"pieza": "E2", "codigo": 6}
    P->>A: VIS_B0..CLS_B1 = 0110
    P->>A: VIS_OK = 1
    A->>P: VIS_SOLICITA = 0
    P->>A: VIS_OK = 0
```

<p align="center">
  <img src="media/img/puente_vision_consola.png" alt="Consola del puente de visión conectado a IRC5_ABEL" width="700px">
</p>

#### Organización del código

En el robot real todo el programa debe ir en un solo módulo, así que [`MOD_Abel_Main.mod`](rapid/robot_real_rw515/MOD_Abel_Main.mod) está dividido en cinco partes:

| Parte | Contenido |
|---|---|
| 1) Datos | `RECORD receta` y `tblRecetas`, herramienta, workobjects, puntos de agarre y cajas, posiciones articulares, velocidades, alturas y tiempos |
| 2) Señales y banderas | Variables `signaldi` / `signaldo` con nombres lógicos, `sSenalPinza`, `bAbelEnBanda` |
| 3) Estados y contadores | Estados, resultados, códigos de pieza y de falla, modo simulación, contadores |
| 4) Rutinas de E/S | `ConfigurarIO`, `EsperarPiezaEnBanda`, `SolicitarInspeccion`, `DecidirCaja`, pinza y banda |
| 5) Programa | `main`, `CicloEstacion4`, `TomarDeBanda`, `DejarEnSlot`, `IrAHomeAbel`, `TrapStop`, `Falla`, registro |

La versión anterior para RW 6 ([`rapid/simulacion_rw6/`](rapid/simulacion_rw6/)) separa lo mismo en `MOD_Abel_Datos`, `MOD_Abel_IO` y `MOD_Abel_Main`, e incluye la recepción en el fixture desde la estación 3.

#### Lógica de operación

```mermaid
flowchart TD
    I[InicializarEstacion<br/>ConfigurarIO, TRAP de STOP, salidas seguras] --> IDLE{IDLE<br/>START o HOME}
    IDLE -- HOME --> H[IrAHomeAbel] --> IDLE
    IDLE -- START --> R[LeerReceta<br/>HMI_REC0/1] --> H2[IrAHomeAbel]
    H2 --> W[WAIT: EsperarPiezaEnBanda<br/>pide foto hasta que haya pieza]
    W --> D[RUN: DecidirCaja según receta]
    D --> T[TomarDeBanda<br/>banda detenida, MoveL, cerrar pinza]
    T --> S{Resultado}
    S -- APROBADO --> C1[Caja 1]
    S -- RECHAZADO --> C2[Caja 2]
    S -- REPROCESO --> C3[Caja 3]
    C1 & C2 & C3 --> K[DONE: contadores, E4_registro.csv, pulso HMI_CICLO]
    K -- sin STOP --> W
    K -- STOP --> IDLE
    W & T & C1 & C2 & C3 -. falla o STOP .-> F[FAULT: banda parada, HMI_FALLA = 1<br/>espera RESET]
    F --> I
```

1. `InicializarEstacion` asocia las señales, conecta la interrupción de STOP, deja la banda parada y, si la pinza quedó cerrada, pide retirar la pieza y RESET antes de abrirla.
2. En IDLE espera START (o HOME, que lleva el robot a casa y vuelve a esperar).
3. Lee la receta de `HMI_REC0/1` y va a HOME.
4. **WAIT:** pide fotos hasta que la visión vea una pieza (`NADA` = banda vacía).
5. **RUN:** `DecidirCaja` compara la pieza con la receta.
6. `TomarDeBanda`: con la banda detenida, aproximación a 100 mm, `MoveL` a `v50` con zona `fine`, cierra la pinza y sube.
7. `DejarEnSlot`: revisa que la caja no esté llena (10 piezas), baja, abre la pinza, sube y vuelve a HOME.
8. **DONE:** actualiza contadores, escribe una línea en `HOME:/E4_registro.csv` (fecha, hora, receta, resultado, tiempo de ciclo) y da un pulso en `HMI_CICLO`. Repite mientras no haya STOP.

#### HMI en el FlexPendant (ScreenMaker)

La HMI ([`hmi/HMI_Abel/`](hmi/HMI_Abel/)) aparece en el menú ABB del FlexPendant como **"HMI Estacion 4"**:

- **Mando:** START, HOME y RESET (pulsadores: 1 mientras se presionan), STOP (queda activo hasta "Quitar STOP").
- **Receta:** C0, E1, E2 o E3, elegida antes de START.
- **Estado:** `nEstado` y LEDs de STOP, falla, pinza y ciclo terminado.
- **Conteos:** inspeccionadas, aprobadas, rechazadas, reproceso, fallas y tiempo del último ciclo; abajo, el texto de la última falla.

<p align="center">
  <img src="media/img/hmi_flexpendant.png" alt="HMI Estacion 4 en el FlexPendant" width="600px">
</p>

La pantalla se genera por script ([`_generador/build_hmi.ps1`](hmi/HMI_Abel/_generador/build_hmi.ps1)) y se compila con el FlexPendant SDK 5.15 en ScreenMaker. La app compilada (`TpsViewHMI_Abel.dll`) va en `HOME` del controlador.

#### Fallas y seguridad

| Código | Falla |
|---|---|
| 1 | STOP desde la HMI |
| 2 | Bloqueo de la transferencia E3 → E4 |
| 3 | Fixture ocupado |
| 4 | Violación de la zona compartida (banda) |
| 6 | Visión sin respuesta o código no válido |
| 7 | Pick fallido |
| 8 | Contenedor lleno |
| 9 | Falla de la banda |

- **STOP inmediato:** `TRAP TrapStop` (`ISignalDI` sobre `HMI_STOP`) hace `StopMove`, `ClearPath`, `StartMove` y pasa a FAULT. Recuperación: quitar STOP → RESET.
- En FAULT la banda se para, se bajan las señales de transferencia y visión, y el programa espera RESET antes de reiniciar desde `main` (`ExitCycle`).
- La banda no se mueve con Abel en su zona (`bAbelEnBanda`) y nunca se activan `FWD_Conveyor` y `BWD_Conveyor` a la vez (se verifica con `DOutput`).
- `IrAHomeAbel` sube 120 mm antes de ir a HOME; si la muñeca está cerca de la singularidad (|eje 5| < 5°) sube con `MoveJ` en lugar de `MoveL`, y si el punto de subida está fuera de alcance (`ERR_ROBLIMIT` de `CalcJointT`) va directo a HOME.
- `bSimulacion` y `bSimVision` permiten probar en RobotStudio sin la estación 3 ni la cámara.

#### Instrucciones y funciones de RAPID utilizadas

| Instrucción / función | Uso en el programa |
|---|---|
| `RECORD` | Tipo `receta` (código, componentes, altura y giro de agarre) |
| `MoveJ` / `MoveL` / `MoveAbsJ` | Aproximaciones, agarre y suelta, HOME y posturas intermedias |
| `Offs` | Puntos de aproximación sobre el agarre y las cajas |
| `CRobT` / `CJointT` / `CalcJointT` | Subida antes de HOME y detección de singularidad o puntos fuera de alcance |
| `ConfJ \Off` / `ConfL \Off` | Evitar paradas por cambio de configuración |
| `AliasIO` | Asociar los nombres lógicos con las señales del IRC5 |
| `Set` / `Reset` / `SetDO` / `PulseDO` | Pinza, banda, estado de 3 bits y pulso de ciclo |
| `DInput` / `DOutput` | Leer órdenes, bits de visión y verificar la banda |
| `WaitDI` / `WaitUntil \MaxTime \TimeFlag` | Handshake de visión, órdenes de la HMI y tiempos máximos |
| `GripLoad` | Carga de la pieza agarrada |
| `CONNECT` / `ISignalDI` / `TRAP` | STOP inmediato desde la HMI |
| `StopMove` / `ClearPath` / `StartMove` | Frenar el robot sobre su trayectoria |
| `ExitCycle` | Reiniciar desde `main` después de una falla |
| `ClkReset` / `ClkStart` / `ClkRead` | Tiempo de ciclo |
| `Open` / `Write` / `Close` | Registro `E4_registro.csv` en el controlador |
| `TEST` / `IF` / `WHILE` | Selección de caja, receta y lazo de ciclos |
| `FUNC` | `EsperarPiezaEnBanda`, `SolicitarInspeccion`, `DecidirCaja`, `BandaDetenida`, `OtroCiclo` |
| `ERROR` / `TRYNEXT` | Manejo de `ERR_ROBLIMIT` en `IrAHomeAbel` y de errores de archivo |
| `TPErase` / `TPWrite` | Mensajes de estado en el FlexPendant |

### 3. Resultados

**En RobotStudio** (sistema virtual `Abel_RW515`, RW 5.15):

- El ciclo completo corre desde la HMI del FlexPendant virtual: START, receta, inspección simulada, agarre y depósito en las tres cajas (ej.: 3 / 1 / 1 piezas, 11.7 s por ciclo).
- Se probaron STOP inmediato, RESET y HOME desde la HMI.
- Se probó el handshake de visión contra el controlador virtual con el puente.

**En la versión RW 6** (controlador virtual `IRB140_6_81`) la HMI fue un dashboard de Node-RED conectado por ABB IoT Gateway → OPC UA; la lectura y escritura de señales funcionó de punta a punta. Ver [`nodered/`](nodered/) y [`docs/PASOS_simulacion_NodeRED.pdf`](docs/PASOS_simulacion_NodeRED.pdf).

**En el robot real** (IRC5_ABEL):

- Se grabaron el punto de agarre en la banda y las tres cajas, y la rutina banda → visión → caja funcionó en el robot.
- El puente de visión se conectó a IRC5_ABEL y escribió las señales sin error.
- La visión clasificó correctamente **59 de 61** fotos etiquetadas de la celda; las dos que fallan tienen la mano del operario sobre el tubo y salen como `VARIAS` (se rechazan, que es lo seguro).

**Visión sobre la banda** (rectángulo amarillo: región de la banda; rojo: accesorio blanco; azul: tubos)

| | | |
|---|---|---|
| <img src="media/vision/union.jpg" width="260px"><br>UNION | <img src="media/vision/tee.jpg" width="260px"><br>TEE | <img src="media/vision/e1.jpg" width="260px"><br>E1 |
| <img src="media/vision/e2.jpg" width="260px"><br>E2 | <img src="media/vision/e3.jpg" width="260px"><br>E3 | <img src="media/vision/e2_inc.jpg" width="260px"><br>E2_INC |
| <img src="media/vision/e3_inc.jpg" width="260px"><br>E3_INC | <img src="media/vision/varias.jpg" width="260px"><br>VARIAS | <img src="media/vision/nada.jpg" width="260px"><br>NADA |

### 4. Análisis

- **RobotWare 5.15 vs. 6.** La primera versión se hizo con Node-RED e IoT Gateway sobre un controlador virtual RW 6. Al confirmar que Abel tiene RW 5.15 (no soportado por el IoT Gateway) la HMI pasó al FlexPendant con ScreenMaker y el enlace con la cámara al PC SDK. El RAPID cambió poco: se quitó `ERR_OUTSIDE_REACH`, que no existe en 5.15, y todo se juntó en un solo módulo.
- **Señales virtuales.** Usar señales virtuales propias en vez de `DI_01..06` evita tocar las entradas y salidas físicas que comparten otros grupos, y con `AliasIO` el mismo programa sirve para la simulación y el robot real cambiando solo el `.cfg`.
- **Visión simple y robusta.** Medir el accesorio en diámetros de tubo hizo la clasificación independiente de la altura de la cámara; medir área en píxeles no servía (un E3 completo se veía más pequeño que otras piezas). Contar solo los tubos que tocan el accesorio evitó confundir ensambles con piezas sueltas.
- **Detectar vs. decidir.** La visión solo reporta la pieza; la receta y la caja las decide Abel. Así cambiar las reglas de clasificación es cambiar `DecidirCaja`, sin tocar Python.
- **Handshake por nivel.** En la versión inicial `VIS_SOLICITA` era un pulso de 0.2 s y se perdía cuando el PC leía cada 0.5 s; con la señal mantenida hasta `VIS_OK` no se pierden solicitudes.
- **Singularidades.** La herramienta inclinada 30° deja el eje 5 cerca de 0 en algunas posturas; por eso la subida a HOME revisa el eje 5 y se añadió `jSobreContenedores` para evitar que el robot pasara por encima de sí mismo.

## 📷 Evidencias

**Video de la práctica:** [COMPLETAR enlace]

**Robot real**

<p align="center">
  <img src="media/img/real_agarre.png" alt="Robot real tomando la pieza de la banda" width="45%">
  <img src="media/img/real_deposito.png" alt="Robot real dejando la pieza en la caja" width="45%">
</p>

**Simulación en RobotStudio**

<p align="center">
  <img src="media/img/estacion_robotstudio.png" alt="Estación 4 en RobotStudio" width="45%">
  <img src="media/img/sim_ciclo.png" alt="Simulación del ciclo completo" width="45%">
</p>

**Dashboard de Node-RED (versión RW 6)**

<p align="center">
  <img src="media/img/nodered_dashboard.png" alt="Dashboard de Node-RED" width="600px">
</p>

**Videos**

| Video | Contenido |
|---|---|
| [`real_ciclo_completo.mp4`](media/videos/real_ciclo_completo.mp4) | Robot real: ciclo banda → visión → caja |
| [`real_vision_puente.mp4`](media/videos/real_vision_puente.mp4) | Robot real: detección de la cámara y respuesta de Abel |
| [`sim_hmi_flexpendant.mp4`](media/videos/sim_hmi_flexpendant.mp4) | Simulación en RobotStudio con la HMI del FlexPendant |
| [`sim_nodered.mp4`](media/videos/sim_nodered.mp4) | Dashboard de Node-RED (versión RW 6) |

**Estación de RobotStudio** ([`robotstudio/`](robotstudio/))

- [`PF_Estacion4_Abel.rspag`](robotstudio/PF_Estacion4_Abel.rspag): estación de la versión RW 6 (IRB 140, pinza, fixture, banda y contenedores).
- Para abrirla: RobotStudio > Archivo > Abrir > seleccionar el `.rspag` (*Unpack and Work*).

**Guías** ([`docs/`](docs/))

- [`PASOS_RW515_HMI_FlexPendant.txt`](docs/PASOS_RW515_HMI_FlexPendant.txt): controlador virtual RW 5.15 y HMI con ScreenMaker.
- [`PASOS_subir_al_robot_real.txt`](docs/PASOS_subir_al_robot_real.txt) y [`PASOS_robot_real.pdf`](docs/PASOS_robot_real.pdf): carga de señales, programa y HMI en IRC5_ABEL.
- [`PASOS_simulacion_NodeRED.pdf`](docs/PASOS_simulacion_NodeRED.pdf): arranque de la simulación con Node-RED.

## ✅ Conclusiones

- La estación 4 inspecciona y entrega el producto de forma autónoma: la cámara detecta la pieza, Abel decide según la receta y la deja en la caja de APROBADO, RECHAZADO o REPROCESO, con contadores y registro de cada ciclo.
- Separar la detección (PC) de la decisión (robot) dejó una interfaz mínima de 4 bits + handshake, fácil de probar en simulación y de llevar al robot real.
- La compatibilidad con la versión de RobotWare del robot real condiciona toda la arquitectura de comunicación: lo que funcionaba con IoT Gateway en RW 6 hubo que rehacerlo con ScreenMaker y PC SDK para RW 5.15.
- La máquina de estados con STOP por interrupción, fallas con RESET y enclavamientos de banda hace que la estación se detenga en un estado seguro y se pueda recuperar sin reiniciar el controlador.

## 📚 Referencias

- Guía del Proyecto Final – Robótica Industrial 2026-II, Universidad Nacional de Colombia ([`guia/`](guia/)).
- ABB Robotics. *Technical reference manual – RAPID Instructions, Functions and Data types* (RobotWare 5).
- ABB Robotics. *Operating manual – RobotStudio*.
- ABB Robotics. *Application manual – ScreenMaker* y *FlexPendant SDK*.
- ABB Robotics. *PC SDK – Developer's guide*.
- ABB Robotics. *Product specification – IRB 140*.
- OpenCV documentation – Color spaces, contours and convexity defects.

</div>
