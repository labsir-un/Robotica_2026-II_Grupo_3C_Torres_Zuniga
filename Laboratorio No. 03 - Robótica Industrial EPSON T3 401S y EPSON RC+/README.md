<div align="center">

<picture>
  <source srcset="https://imgur.com/5bYAzsb.png" media="(prefers-color-scheme: dark)">
  <source srcset="https://imgur.com/Os03JoE.png" media="(prefers-color-scheme: light)">
  <img src="https://imgur.com/Os03JoE.png" alt="Escudo Universidad Nacional de Colombia" width="320px">
</picture>

# Lab 03 - Robótica Industrial EPSON T3-401S y EPSON RC+ 7.0

## Grupo 3C

<p>
  <img alt="Universidad Nacional de Colombia" src="https://img.shields.io/badge/Universidad%20Nacional%20de%20Colombia-Bogot%C3%A1-2c3e50">
  <img alt="Semestre" src="https://img.shields.io/badge/Semestre-2026--II-009879">
  <img alt="Curso" src="https://img.shields.io/badge/Curso-Rob%C3%B3tica-6f42c1">
  <img alt="Estado" src="https://img.shields.io/badge/Estado-Editable-1f883d">
</p>

</div>

<div align="justify">

## 👥 Integrantes del grupo

| Integrante | Correo | GitHub |
|---|---|---|
| Daniel Alejandro Torres Sanabria | datorressa@unal.edu.co | [@DanielTorresS](https://github.com/DanielTorresS) |
| Janpier Sebastian Zuñiga Ramos | jzunigar@unal.edu.co | [@jzunigar](https://github.com/jzunigar) |

## 🎯 Objetivos

- Comparar las características técnicas del EPSON T3-401S con las del Yaskawa Motoman MH6 y el ABB IRB 140.
- Identificar cómo se define y se usa la posición Home del T3-401S.
- Mover el T3-401S manualmente desde EPSON RC+ 7.0 por articulaciones y en cartesiano (traslaciones en X, Y, Z y rotación U) y manejar los niveles de velocidad.
- Entender las aplicaciones de EPSON RC+ 7.0, cómo mueve el manipulador y cómo se comunica con él, y compararlo con RoboDK y RobotStudio.
- Analizar el diseño del gripper neumático por vacío del laboratorio y configurarlo con las E/S digitales del robot para levantar un huevo de forma segura.
- Programar en EPSON RC+ 7.0 una rutina que lleve dos huevos por las 30 posiciones de una cubeta 6 × 5 con saltos de caballo de ajedrez, simularla y ejecutarla en el robot.
- Equipos empleados: robot SCARA EPSON T3-401S (controlador integrado), PC con EPSON RC+ 7.0 conectado por USB, gripper de vacío del laboratorio, cubeta de 30 huevos y 2 huevos.

## 🧰 Recursos utilizados

- **Robot:** EPSON T3-401S, SCARA de 4 ejes con el controlador integrado en la base.
- **Software:** EPSON RC+ 7.0 (programación, simulación, movimiento manual y E/S).
- **Lenguaje:** SPEL+.
- **Efector final:** ventosa de vacío montada en el eje 4, accionada por la salida digital 9 del robot.
- **Evidencias adjuntas:**

| Carpeta | Contenido |
|---|---|
| [`epson/EPSONT3/`](epson/EPSONT3/) | Proyecto de EPSON RC+ 7.0: [`Main.prg`](epson/EPSONT3/Main.prg) con la rutina de los huevos y [`robot1.pts`](epson/EPSONT3/robot1.pts) con los puntos (anexo de la guía) |
| [`media/fotos/`](media/fotos/) | Celda, posición inicial y final, gripper levantando el huevo |
| [`media/img/`](media/img/) | Recorrido de los huevos, plano de planta, puntos enseñados, CAD y esquema del gripper |
| [`cad/`](cad/) | Modelo STEP del gripper compartido por el docente para la simulación en RC+ |
| [`guia/`](guia/) | Guía del laboratorio |

## 📝 Desarrollo

### 1. Preparación

#### EPSON T3-401S vs. Motoman MH6 vs. ABB IRB 140

| Característica | EPSON T3-401S | Yaskawa Motoman MH6 | ABB IRB 140 |
|---|---|---|---|
| Tipo | SCARA | Antropomórfico | Antropomórfico |
| Grados de libertad | 4 (J1, J2, J3 lineal, J4) | 6 (S, L, U, R, B, T) | 6 (ejes 1 a 6) |
| Carga | 1 kg nominal, 3 kg máx. | 6 kg | 6 kg |
| Alcance | 400 mm (brazo 1: 225 mm, brazo 2: 175 mm) | 1422 mm | 810 mm |
| Carrera vertical | 150 mm (J3) | — | — |
| Repetibilidad | ±0.02 mm (J1+J2 y J3), ±0.02° (J4) | ±0.08 mm | ±0.03 mm |
| Rango J1 / eje 1 | ±132° | ±170° | ±180° |
| Rango J2 / eje 2 | ±141° | +155° / −90° | +110° / −90° |
| Rango J3 / eje 3 | 150 mm | +250° / −175° | +50° / −230° |
| Rango J4 / eje 4 | ±360° | ±180° | ±200° |
| Velocidad máxima | 3700 mm/s (J1+J2), 1000 mm/s (J3), 2600 °/s (J4) | 220 / 200 / 220 °/s (ejes 1–3), hasta 610 °/s en la muñeca | 200 / 200 / 260 °/s (ejes 1–3), hasta 450 °/s en la muñeca |
| Masa | 16 kg | 130 kg | 98 kg |
| Montaje | Mesa | Piso, pared o techo | Piso, pared, invertido o en ángulo |
| Controlador | Integrado en la base (sin gabinete externo) | Yaskawa DX100 | ABB IRC5 |
| E/S | 18 entradas y 12 salidas estándar; 6 entradas y 4 salidas en la mano | Tarjetas de E/S del DX100 | Tarjetas de E/S del IRC5 |
| Neumática de usuario | 2 tubos ø6 mm y 1 tubo ø4 mm (0.59 MPa) por el brazo | Por la muñeca (opcional) | Por el brazo |
| Lenguaje | SPEL+ | INFORM III (`.JBI`) | RAPID (`.mod` / `.sys`) |
| Software | EPSON RC+ 7.0 | MotoSim EG-VRC | RobotStudio |
| Aplicaciones típicas | Pick and place rápido, ensamble de piezas pequeñas, empaque, dispensado sobre un plano | Manipulación, empaque, ensamble, dispensado, soldadura por arco ligera | Piezas pequeñas, ensamble, soldadura por arco, desbarbado, pulido |

- El T3 es otro tipo de robot: un SCARA de 4 ejes que trabaja en un plano con una carrera vertical corta. No puede inclinar la herramienta, pero en ese plano es más rápido (3700 mm/s) y más repetible (±0.02 mm) que los dos antropomórficos.
- Carga y alcance son mucho menores (1–3 kg y 400 mm, frente a 6 kg y 810–1422 mm del MH6 y el IRB 140): está hecho para piezas pequeñas sobre una mesa, como los huevos de esta práctica.
- No tiene gabinete de controlador ni baterías de encoder: el controlador va dentro de la base y se programa directamente desde el PC.

#### Configuración Home

En el T3 no hay una posición Home de fábrica como las del DX100: los encoders son absolutos, así que el robot conoce su posición al encender y no necesita buscar el origen. **Home es una posición de reposo que define el usuario**:

- Se define con `HomeSet` (posición de cada articulación en pulsos de encoder) y `Hordr` (en qué orden llega cada articulación), o desde **Tools → Robot Manager → Home Config**: se escriben los pulsos o se lleva el robot a la pose deseada y se presiona *Read current position*.
- Se ejecuta con el comando `Home` o con el botón **Home** de **Robot Manager → Control Panel**.
- Lo usual es que en el primer paso suba J3 (para no arrastrar la herramienta) y después se muevan J1, J2 y J4.

En el laboratorio, el Home de trabajo es el punto **P0 "Home"** del archivo de puntos, al que el programa va con `Jump P0` al empezar y al terminar (función `IrReposo`): arriba del todo, con la ventosa lejos de la cubeta.

| | X | Y | Z | U |
|---|---|---|---|---|
| P0 Home | 0 mm | 150 mm | 0 mm | 0° |

| Articulación | Posición en Home |
|---|---|
| J1 | ≈ 39,0° |
| J2 | ≈ 138,2° |
| J3 | 0 mm (arriba del todo, el eje Z del T3 va de 0 hacia abajo) |
| J4 | ≈ −177° (lo necesario para que U = 0°) |

- Los ángulos salen de la cinemática inversa del SCARA con los brazos de 225 y 175 mm. Hay dos soluciones (codo a un lado o al otro), pero solo una respeta el límite de ±132° del J1 en Home y en las cuatro esquinas de la cubeta; es la configuración en que se enseñaron los puntos (Righty). Se pueden confirmar en **Jog & Teach** con el modo **Joint**.
- En Home el J2 está a 138°, casi en su límite de 141°. Por eso Home queda en el **radio mínimo de trabajo, 150 mm** (el teórico con J2 = 141° es 142 mm). El radio máximo es la suma de los brazos, **400 mm**.

> Resolución del encoder: J1 y J2 0.000439 °/pulso, J3 0.000799 mm/pulso y J4 0.005017 °/pulso, para pasar los pulsos de Home Config a grados y milímetros.

#### Movimiento manual

El T3 no trae teach pendant (es opcional), así que el movimiento manual se hace desde **EPSON RC+ 7.0**:

1. Conectar el PC al robot por USB y abrir el proyecto. Verificar en **Setup → PC to Controller Communications** que la conexión esté activa.
2. Abrir **Tools → Robot Manager** (`F6`).
3. En **Control Panel**: liberar la parada de emergencia con **Reset**, presionar **MOTOR ON** y dejar **POWER LOW**.
4. Ir a la pestaña **Jog & Teach** y escoger el modo en **Mode**:

| Modo | Botones | Qué mueve |
|---|---|---|
| **Joint** | `+J1 −J1` … `+J4 −J4` | Cada articulación por separado: J1 y J2 giran los brazos, J3 sube y baja el eje, J4 gira la herramienta |
| **World** | `+X −X`, `+Y −Y`, `+Z −Z`, `+U −U` | Traslación del TCP en X, Y, Z respecto a la base; `U` es la rotación de la herramienta alrededor de Z |
| **Tool** | Iguales a World | Los mismos movimientos, en el sistema de la herramienta activa |
| **Local** | Iguales a World | Los mismos movimientos, en un sistema local definido por el usuario (útil para alinear con la cubeta) |

- **Traslaciones:** en World, Tool o Local, `X`, `Y` y `Z` mueven el TCP en línea recta sin cambiar la orientación.
- **Rotaciones:** el SCARA solo puede girar alrededor del eje vertical, con `U`. No tiene rotaciones en X ni en Y.
- Los botones se accionan con el mouse: un clic mueve un paso (Short, Medium o Long) y mantenerlo presionado mueve de forma continua.
- La pose actual se ve en la misma pestaña, en coordenadas cartesianas y articulares. Con **Teach** se guarda como punto (P0, P1, …).

#### Niveles de velocidad

En **Jog & Teach** la velocidad se controla con dos ajustes:

| Ajuste | Opciones | Valores |
|---|---|---|
| **Speed** | Low / High | Continuo en XYZ: 10 mm/s en Low y 50 mm/s en High. Por pasos: 1/5 de la velocidad PTP por defecto en Low y la velocidad PTP por defecto en High |
| **Jog Distance** | Continuous / Long / Medium / Short | Por defecto Short 0.1, Medium 1 y Long 10 (mm o grados según el modo) |

- **Cambio de nivel:** se selecciona Low o High en el grupo **Jogging**, y el paso en **Jog Distance**. Al abrir el Robot Manager arranca siempre en Low.
- **En pantalla:** la opción marcada en Speed y en Jog Distance muestra el nivel activo. El indicador **Power** del Control Panel dice si los servos están en Low o High. El movimiento manual siempre se hace en baja potencia.
- **En el programa:** `Speed` y `Accel` fijan la velocidad de los movimientos PTP (1–100 %) y `SpeedS` y `AccelS` la de los movimientos lineales (en mm/s).

### 2. Implementación

#### EPSON RC+ 7.0: aplicaciones y comunicación con el T3

EPSON RC+ 7.0 es el entorno de desarrollo de los robots EPSON:

- **Programación** en SPEL+, un lenguaje multitarea, con editor, depurador y administrador de proyectos.
- **Robot Manager:** motores, potencia, movimiento manual, enseñanza de puntos y configuración de Home.
- **Simulador 3D:** se arma la celda, se simula el programa y se revisan colisiones antes de mover el robot real.
- **Monitores:** E/S, tareas y estado del controlador, y respaldo y restauración de la configuración.
- **Opciones:** visión (Vision Guide), control de fuerza y bus de campo.

**¿Qué hace para mover el manipulador?** Compila el programa SPEL+ y lo envía al controlador del T3. El controlador interpreta cada instrucción (`Go`, `Jump`, `Move`, …), resuelve la cinemática inversa del SCARA, planifica el perfil de velocidad y aceleración, y cierra los lazos de posición de los cuatro servomotores. El PC no controla los motores: carga el programa, lo arranca y muestra el estado.

**¿Cómo se comunica?** Por **USB** (la que se usó, conector USB B del robot) o por **Ethernet**, configuradas en **Setup → PC to Controller Communications**. Con el programa ya cargado, el robot puede funcionar sin el PC.

#### Tipos de trayectoria en EPSON RC+ 7.0

| Comando | Tipo | Trayectoria del TCP | Velocidad |
|---|---|---|---|
| `Go` | PTP | Libre (todas las articulaciones interpolan juntas) | `Speed` / `Accel` (%) |
| `Jump` | PTP en arco | Sube hasta `LimZ`, se mueve sobre el destino y baja; el perfil se ajusta con `Arch` | `Speed` / `Accel` |
| `Jump3`, `Jump3CP` | Arco en 3D | Se aleja en línea recta, se desplaza y se acerca en línea recta (`Jump3CP` hace todo en línea recta) | `Speed` o `SpeedS` |
| `Move` | Lineal (CP) | Línea recta | `SpeedS` / `AccelS` (mm/s) |
| `Arc`, `Arc3` | Circular (CP) | Arco por un punto intermedio (en el plano o en 3D) | `SpeedS` / `AccelS` |
| `Pass` | PTP aproximado | Pasa cerca de los puntos sin detenerse | `Speed` |
| `Curve` + `CVMove` | Curva libre (CP) | Curva suave por una lista de puntos | `SpeedS` |

`Jump` es el movimiento natural para pick and place: subir, desplazarse y bajar en una sola instrucción. Es el que conviene para llevar un huevo de una casilla a otra sin rozar la cubeta ni el otro huevo.

| | EPSON RC+ 7.0 | RoboDK | RobotStudio |
|---|---|---|---|
| Articular / PTP | `Go` | `MoveJ` | `MoveJ`, `MoveAbsJ` |
| Lineal | `Move` | `MoveL` | `MoveL` |
| Circular | `Arc`, `Arc3` | `MoveC` | `MoveC` |
| Pick and place en arco | `Jump` (una instrucción) | Se arma con varios `MoveJ`/`MoveL` | Se arma con varios `MoveL` y `Offs` |
| Aproximación entre puntos | `Pass`, `CP` | Redondeo (blending) | Zonas `z10`, `fine` |

#### EPSON RC+ 7.0 vs. RoboDK vs. RobotStudio

| Aspecto | EPSON RC+ 7.0 | RoboDK | RobotStudio |
|---|---|---|---|
| Fabricante | EPSON | Independiente | ABB |
| Robots | Solo EPSON (SCARA, 6 ejes, cartesianos) | Más de mil modelos de muchas marcas | Solo ABB |
| Lenguaje | SPEL+ nativo | Programa genérico + post-procesador (o API en Python) | RAPID nativo |
| Simulación | Simulador 3D del mismo entorno | Modelo cinemático propio | Controlador virtual con el RobotWare real |
| Uso principal | Programar, mover y poner en marcha el robot real | Programación fuera de línea y trayectorias calculadas | Gemelo digital y puesta en marcha de celdas ABB |
| E/S y lógica de celda | Completa: E/S, tareas, visión, fuerza | Básica | Completa: señales, Smart Components |
| Conexión al robot | USB o Ethernet, directa | Driver por marca (Ethernet) | Ethernet al IRC5 |
| Sistemas operativos | Windows | Windows, Linux, macOS | Windows |

- **EPSON RC+ 7.0** es a la vez el entorno de programación y el "pendant" del T3: con él se mueve el robot, se enseñan puntos y se depura en el robot real. Es la herramienta indispensable para un robot EPSON.
- **RoboDK** sirve para cualquier marca y es la mejor opción cuando la trayectoria sale de un cálculo (como el astroide del Lab 02), pero no corre el software del controlador.
- **RobotStudio** da la simulación más fiel porque ejecuta el RobotWare real, pero solo para ABB.
- Para nosotros, RC+ es la herramienta de trabajo del robot EPSON, RobotStudio la de poner en marcha una celda ABB con certeza, y RoboDK el puente para llevar trayectorias calculadas a cualquier robot.

#### Gripper neumático por vacío

Se usó el gripper de vacío que ya tiene el laboratorio montado en el T3; no se fabricó ninguna pieza. El docente compartió su modelo CAD ([`cad/GripperEA_RC7.stp`](cad/GripperEA_RC7.stp)) para representarlo en el simulador de EPSON RC+ 7.0, y de ese mismo modelo se tomaron las cotas que se muestran aquí: un soporte que se abraza al eje del J4 y lleva la ventosa desplazada a un lado. El trabajo del grupo fue integrarlo a la rutina: la salida que lo acciona, los tiempos de agarre y suelta y la altura de agarre.

<p align="center">
  <img src="media/img/gripper_cad_iso.png" alt="Modelo CAD del gripper con la ventosa ensamblada" width="650px">
</p>

| Pieza del CAD | Medidas | Función |
|---|---|---|
| Soporte / abrazadera | 112 × 52 mm, agujero ø16 mm partido con tornillo de apriete transversal (ø6,5 mm) | Se abraza al eje del J4 (ø16 mm según el manual del T3) y lleva la ventosa a 68,4 mm del eje; la pared vertical rigidiza la placa |
| Portaventosa roscado | ø12,7 mm (rosca de 1/2") con collar de ø17 mm, 51 mm de largo | Atraviesa la placa y conduce el vacío hasta la ventosa |
| Dos tuercas hexagonales | Para la rosca de 1/2" | Fijan el portaventosa a la placa, una por encima y otra por debajo, y permiten ajustar la altura |
| Adaptador | ø14,3 mm, 13,5 mm de alto | Une el portaventosa con el cuello de la ventosa |
| Ventosa de fuelle | ø47 mm, 34 mm de alto, cuello de ø16–18 mm | Se adapta a la curvatura del huevo; el fuelle amortigua el contacto al bajar |

<p align="center">
  <img src="media/img/gripper_cad_cotas.png" alt="Cotas principales del gripper" width="900px">
</p>

<p align="center">
  <img src="media/fotos/ventosa_detalle.jpg" alt="Ventosa montada en el eje 4 sujetando un huevo" width="380px">
</p>

**TCP de la herramienta.** La ventosa no está en el eje del J4 sino a 68,4 mm. El programa trabaja con `Tool 0` (el TCP es el eje del J4) y compensa ese desplazamiento al **enseñar los puntos con la ventosa apoyada sobre el huevo**: las coordenadas guardadas son las del eje del J4 cuando la ventosa está en la celda. Como U no cambia en toda la rutina (U = 0°), el desplazamiento es el mismo en todas las celdas y `Pallet` lo conserva al interpolar. Si se quisiera girar la herramienta habría que definir el TCP real con `TLSet` o con el **Tool Wizard** (**Robot Manager → Tools**); con las cotas del CAD quedaría cerca de `XY(68.4, 0, -40, 0)`.

**Funcionamiento.** Con la salida digital en On, la electroválvula deja pasar aire al eyector Venturi, que genera vacío en la ventosa y sujeta el huevo. Con la salida en Off se corta el aire, el vacío se pierde y el huevo se suelta.

| Componente neumático | Función |
|---|---|
| Ventosa, portaventosa y soporte | Ver el CAD arriba |
| Manguera neumática (azul) | Lleva el vacío hasta el portaventosa siguiendo el brazo |
| Generador de vacío (Venturi) | Convierte el aire comprimido en vacío, sin bomba |
| Electroválvula 3/2 NC, 24 V DC | Abre y cierra el aire según la salida del robot; normalmente cerrada, así que sin señal no hay vacío |
| Unidad FRL | Filtra y regula la presión de la línea |

**Configuración de las E/S.** El programa define las señales al inicio de `Main.prg`:

| Constante | Valor | Uso |
|---|---|---|
| `DO_VACIO` | Salida digital 9 (E/S estándar) | Electroválvula del eyector: `On DO_VACIO` toma, `Off DO_VACIO` suelta |
| `DI_VACIO` | Entrada digital 9 | Vacuostato para confirmar el agarre |
| `USAR_SENSOR` | 0 | No se usó el vacuostato: se espera un tiempo fijo |
| `USAR_SOPLO` | 0 | Sin pulso de soplo al soltar |
| `T_AGARRE` | 0,6 s | Espera tras activar el vacío, antes de subir |
| `T_SOLTAR` | 0,5 s | Espera tras cortar el vacío, antes de subir |

- El T3 tiene 18 entradas y 12 salidas en la E/S estándar (parte posterior) y 6 entradas y 4 salidas en la E/S de la mano; se usó la salida 9 de la estándar.
- Con `USAR_SENSOR = 1` el programa espera hasta 2 s a que el vacuostato confirme el agarre (`Wait Sw(DI_VACIO) = On, T_SENSOR`) y, si no llega, apaga el vacío, sube y detiene la rutina con el error 8002.

<p align="center">
  <img src="media/img/esquema_gripper.png" alt="Esquema neumático y eléctrico del gripper de vacío" width="900px">
</p>

#### Rutina de los huevos con salto de caballo

**Planteamiento.** Hay que pasar dos huevos por las 30 posiciones de la cubeta, alternando un huevo y otro, y cada huevo solo puede saltar como el caballo del ajedrez (dos casillas en una dirección y una en la perpendicular). Los huevos empiezan en esquinas opuestas.

Las celdas se nombran **(columna, fila)**, con 6 columnas y 5 filas; el huevo A arranca en (1,1) y el B en la esquina opuesta, (6,5).

**Solución.** Un único **recorrido de caballo** de las 30 celdas, de (1,1) a (6,5), repartido entre los dos huevos:

- El **huevo A** recorre la primera mitad hacia adelante: 15 celdas, 14 saltos.
- El **huevo B** recorre la segunda mitad hacia atrás, desde (6,5): 15 celdas, 14 saltos.
- Se alternan: A salta, B salta, A salta… 28 saltos en total.

Como cada huevo usa celdas que el otro nunca pisa, **no pueden chocar** y entre los dos pasan por las 30. El recorrido existe porque (1,1) y (6,5) son de distinto color en el tablero, y el caballo cambia de color en cada salto. La ruta está precalculada en `CargarRuta`.

<p align="center">
  <img src="media/img/tablero_caballo.png" alt="Celdas que visita cada huevo" width="560px">
</p>

<p align="center">
  <img src="media/img/recorrido_caballo.png" alt="Saltos de cada huevo" width="900px">
</p>

<details>
<summary><b>Los 28 saltos en orden</b></summary>

| # | Huevo | Salto | # | Huevo | Salto |
|---|---|---|---|---|---|
| 1 | A | (1,1) → (2,3) | 2 | B | (6,5) → (5,3) |
| 3 | A | (2,3) → (1,5) | 4 | B | (5,3) → (6,1) |
| 5 | A | (1,5) → (3,4) | 6 | B | (6,1) → (4,2) |
| 7 | A | (3,4) → (5,5) | 8 | B | (4,2) → (2,1) |
| 9 | A | (5,5) → (6,3) | 10 | B | (2,1) → (3,3) |
| 11 | A | (6,3) → (5,1) | 12 | B | (3,3) → (5,4) |
| 13 | A | (5,1) → (3,2) | 14 | B | (5,4) → (6,2) |
| 15 | A | (3,2) → (1,3) | 16 | B | (6,2) → (4,1) |
| 17 | A | (1,3) → (2,5) | 18 | B | (4,1) → (2,2) |
| 19 | A | (2,5) → (4,4) | 20 | B | (2,2) → (1,4) |
| 21 | A | (4,4) → (5,2) | 22 | B | (1,4) → (3,5) |
| 23 | A | (5,2) → (6,4) | 24 | B | (3,5) → (4,3) |
| 25 | A | (6,4) → (4,5) | 26 | B | (4,3) → (3,1) |
| 27 | A | (4,5) → (2,4) | 28 | B | (3,1) → (1,2) |

</details>

**Validación antes de mover el robot.** `RutaValida` revisa la ruta completa sin mover nada: que todas las celdas estén dentro de la cubeta, que cada salto sea de caballo (`EsCaballo`: $\lvert\Delta c\rvert \cdot \lvert\Delta f\rvert = 2$), que ninguna celda se repita y que se cubran las 30. Durante la rutina, `MoverHuevo` vuelve a comprobar el salto y que la celda de destino esté libre (matriz `Ocupada`); si algo falla, el robot se detiene con un error de usuario (8001 ruta, 8004 celda ocupada).

**Posiciones de la cubeta.** Solo se enseñan tres celdas y el resto lo calcula `Pallet 1, P1, P2, P3, 6, 5`:

<p align="center">
  <img src="media/img/puntos_rc.jpeg" alt="Puntos enseñados en EPSON RC+ 7.0" width="420px">
</p>

| Punto | Etiqueta | Celda | X | Y | Z |
|---|---|---|---|---|---|
| P0 | Home | Reposo | 0 | 150 | 0 |
| P1 | Huevo1 | (1,1), inicio del huevo A | 120 | 150 | −120 |
| P2 | esquina | (6,1), lado largo | −120 | 150 | −120 |
| P3 | Huevo2 | (1,5), lado corto | 120 | 360 | −120 |

- Las columnas avanzan en −X con un paso de 240 / 5 = **48 mm**, y las filas en +Y con un paso de 210 / 4 = **52,5 mm**.
- **Z de agarre: −120 mm**; Home en Z = 0. `AjusteZ` permite corregir la altura de agarre en ±10 mm desde la Command Window sin volver a enseñar los puntos (`main4` baja a la celda (1,1) para calibrarla a ojo).
- Todos los puntos quedan entre **150 y 400 mm** del eje del robot, dentro de la zona de trabajo.

**Movimiento de cada salto.** `Agarrar` y `Soltar` combinan los dos tipos de trayectoria:

1. `Jump` en arco hasta 25 mm sobre la celda (`APROX`), con la altura del arco (`LimZ`) 80 mm por encima de la celda más alta (`ZSegura`), para pasar sobre el otro huevo.
2. `Move` recto y lento (`SpeedS` 30 mm/s) hasta la celda.
3. `On DO_VACIO` y espera de 0,6 s, o `Off DO_VACIO` y espera de 0,5 s (al soltar, 2 mm por encima del punto de agarre).
4. `Move` recto 25 mm hacia arriba antes del siguiente arco.

| Parámetro | Valor |
|---|---|
| Potencia | `Power Low` (`POTENCIA_ALTA = 0`) |
| `Speed` / `Accel` (Jump y Go) | 30 % / 30 % |
| `SpeedS` / `AccelS` (bajadas y subidas rectas) | 30 mm/s / 200 mm/s² |
| Altura del arco sobre la cubeta | 80 mm |
| Aproximación recta | 25 mm |

**Programas del proyecto** (se escogen en la ventana Run de RC+):

| Función | Qué hace |
|---|---|
| `main` | Rutina completa: los dos huevos recorren la cubeta con saltos de caballo (28 saltos) |
| `main1` | Pasa sobre las 30 celdas sin huevos, para revisar P1, P2 y P3 |
| `main2` | Demostración del gripper: levanta el huevo de (1,1), lo sostiene 3 s, lo pasea y lo devuelve |
| `main3` | Devuelve los huevos a las esquinas para repetir la rutina |
| `main4` | Calibración de Z con `AjusteZ` |

#### Diagrama de flujo

```mermaid
flowchart TD
    A([main]) --> B["Preparar: Motor On, Power Low, Tool 0<br/>Speed, Accel, SpeedS, AccelS<br/>Pallet 1 con P1, P2, P3 · ZSegura"]
    B --> C[CargarRuta]
    C --> V{¿RutaValida?}
    V -- No --> E1([Error 8001: no se mueve el robot])
    V -- Sí --> O[Cubeta vacía salvo<br/>las celdas iniciales de A y B]
    O --> H[IrReposo: Jump a P0 Home]
    H --> K[k = 1]
    K --> G{¿k ≤ 14?}
    G -- Sí --> MA["MoverHuevo A:<br/>celda A(k−1) → A(k)"]
    MA --> MB["MoverHuevo B:<br/>celda B(k−1) → B(k)"]
    MB --> I[k = k + 1] --> G
    G -- No --> HF[IrReposo: Jump a P0 Home] --> F([Fin: 30 celdas, 28 saltos])
```

```mermaid
flowchart TD
    S([MoverHuevo]) --> C1{¿Es salto de caballo?}
    C1 -- No --> X1([Error 8001])
    C1 -- Sí --> C2{¿Celda destino libre?}
    C2 -- No --> X2([Error 8004])
    C2 -- Sí --> AG["Agarrar: Jump sobre la celda origen<br/>Move hasta el huevo · On DO_VACIO<br/>Wait 0,6 s · Move 25 mm arriba"]
    AG --> SO["Soltar: Jump sobre la celda destino<br/>Move hasta 2 mm sobre el punto · Off DO_VACIO<br/>Wait 0,5 s · Move 25 mm arriba"]
    SO --> R([Celda destino ocupada])
```

#### Plano de planta

<p align="center">
  <img src="media/img/plano_planta.png" alt="Plano de planta con la cubeta y las posiciones iniciales" width="650px">
</p>

| Elemento | Ubicación |
|---|---|
| EPSON T3-401S | Origen del sistema de la base, sobre la mesa de la celda |
| Cubeta 6 × 5 | Al frente del robot, de x = −120 a 120 mm y de y = 150 a 360 mm (centros de las celdas extremas); columnas 1–6 hacia −X, filas 1–5 hacia +Y |
| Huevo A | Celda (1,1) = P1 (120, 150) |
| Huevo B | Celda (6,5), en diagonal a P1: (−120, 360) |
| Home (P0) | (0, 150), a Z = 0, por encima de la fila 1 |
| PC con EPSON RC+ 7.0 | Fuera de las guardas, conectado por USB |

> Zona de trabajo usada: entre 150 y 400 mm del eje del robot. Z de agarre −120 mm.

<p align="center">
  <img src="media/fotos/posicion_inicial.jpg" alt="Posición inicial: un huevo en cada esquina opuesta" width="600px">
</p>

### 3. Resultados

**Gripper.** La ventosa levantó el huevo sin romperlo y lo sostuvo durante los saltos.

<p align="center">
  <img src="media/fotos/huevo_levantado_1.jpg" alt="El gripper levantando un huevo" width="420px">
  <img src="media/fotos/huevo_levantado_2.jpg" alt="El gripper llevando un huevo a otra casilla" width="420px">
</p>

**Rutina en el robot real.** El T3 movió los dos huevos alternadamente con saltos de caballo, partiendo de las esquinas opuestas.

<p align="center">
  <img src="media/fotos/celda_general.jpg" alt="Celda durante la rutina" width="420px">
  <img src="media/fotos/secuencia_dos_huevos.jpg" alt="Los dos huevos en la cubeta durante la secuencia" width="420px">
</p>

<p align="center">
  <img src="media/fotos/posicion_final.jpg" alt="Final de la rutina" width="600px">
</p>

### 4. Análisis

- **SCARA para pick and place.** El T3 no puede inclinar la herramienta, pero para llevar objetos de un punto a otro de una mesa no le hace falta. Su rigidez vertical, su velocidad y su repetibilidad de ±0.02 mm son justo lo que pide esta tarea.
- **`Jump` + `Move`.** `Jump` sube, desplaza y baja en una sola instrucción, con una altura de arco (`LimZ`) que pasa por encima del otro huevo. Los últimos 25 mm se hacen con `Move`, en línea recta y despacio, para que la ventosa llegue vertical al huevo. Con `Go` el TCP seguiría una trayectoria libre que puede rozar la cubeta.
- **El vacío necesita tiempo.** Sin vacuostato, el programa espera 0,6 s tras activar la salida y 0,5 s tras cortarla. Con el vacuostato (`USAR_SENSOR = 1`) la espera sería la justa y además se detectaría un agarre fallido.
- **Tool 0 con puntos enseñados.** Enseñar los puntos con la ventosa sobre el huevo evitó definir el TCP, porque U es constante en toda la rutina. Es una solución válida mientras no se gire la herramienta.
- **Validar antes de mover.** `RutaValida` y la matriz `Ocupada` detectan cualquier error de la ruta antes de que el robot golpee un huevo.
- **Recorrido repartido.** Dividir un único recorrido de caballo entre los dos huevos garantiza que nunca choquen ni repitan casilla, sin tener que vigilar la posición del otro huevo durante la rutina.
- **Simulación vs. robot real.** El simulador de RC+ usa el mismo programa que el robot, así que lo que se ve en la simulación es lo que hace el robot. Lo que no simula es el vacío, el peso del huevo ni las tolerancias de la cubeta, y eso solo se ajusta en el robot.

## 📷 Evidencias

**Video de la práctica (canal oficial LabSIR):** *(pendiente)*

| Video | Contenido |
|---|---|
| *(pendiente)* | Simulación en EPSON RC+ 7.0 de la trayectoria completa |
| *(pendiente)* | Rutina de los huevos con salto de caballo en el T3-401S real |
| *(pendiente)* | Gripper levantando un huevo |

## ✅ Conclusiones

- El T3-401S es un SCARA de 4 ejes con el controlador integrado: frente al MH6 y el IRB 140 carga y alcanza mucho menos, pero es más rápido y más repetible en el plano, lo que lo hace ideal para pick and place de piezas pequeñas.
- En el T3, Home es una posición de reposo que define el usuario, porque los encoders absolutos no necesitan buscar el origen al encender. En el laboratorio se usó el punto P0 (0, 150, 0), arriba del todo y en el radio mínimo de trabajo, con J2 cerca de su límite.
- EPSON RC+ 7.0 cumple el papel del teach pendant: desde el Robot Manager se mueve el robot por articulaciones o en cartesiano, se ajusta la velocidad con Low/High y el paso con Jog Distance, y se enseñan los puntos.
- El gripper de vacío del laboratorio, con eyector Venturi y una electroválvula accionada por una salida digital del robot, basta para mover huevos sin dañarlos. Aunque la ventosa queda a 68,4 mm del eje del J4, enseñar los puntos con la ventosa sobre el huevo y mantener U constante permitió trabajar con `Tool 0`.
- Repartir un recorrido de caballo de esquina a esquina entre los dos huevos resuelve la restricción de la guía: cada huevo salta solo como caballo, se alternan, nunca coinciden y entre los dos cubren las 30 posiciones; el programa lo valida antes de mover el robot.
- Con `Pallet` bastan tres puntos enseñados para las 30 celdas, y `AjusteZ` corrige la altura de agarre sin volver a enseñarlos.

## 📚 Referencias

- Guía del Laboratorio No. 03 – Robótica Industrial 2026-II, Universidad Nacional de Colombia ([`guia/Guia_Laboratorio_03.pdf`](guia/Guia_Laboratorio_03.pdf)).
- Seiko Epson. *Robot SCARA Serie T – Manual del manipulador*, Rev. 2.
- Seiko Epson. *EPSON RC+ 7.0 (Ver. 7.3) User's Guide*, Rev. 4.
- Seiko Epson. *SPEL+ Language Reference*, EPSON RC+ 7.0.
- Yaskawa Motoman. *MH6 Manipulator – Product specification*.
- ABB Robotics. *Product specification – IRB 140*.

</div>
