<div align="center">

<picture>
  <source srcset="https://imgur.com/5bYAzsb.png" media="(prefers-color-scheme: dark)">
  <source srcset="https://imgur.com/Os03JoE.png" media="(prefers-color-scheme: light)">
  <img src="https://imgur.com/Os03JoE.png" alt="Escudo Universidad Nacional de Colombia" width="320px">
</picture>

# Lab 05 - Robótica de Desarrollo: Phantom X Pincher X100 con ROS 2 Lyrical Luth y RViz

## Grupo 3C

<p>
  <img alt="Universidad Nacional de Colombia" src="https://img.shields.io/badge/Universidad%20Nacional%20de%20Colombia-Bogot%C3%A1-2c3e50">
  <img alt="Semestre" src="https://img.shields.io/badge/Semestre-2026--II-009879">
  <img alt="Curso" src="https://img.shields.io/badge/Curso-Rob%C3%B3tica-6f42c1">
  <img alt="ROS 2" src="https://img.shields.io/badge/ROS%202-Lyrical%20Luth-22314e">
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

- Controlar las articulaciones del robot Phantom X Pincher X100 utilizando ROS 2 Lyrical Luth.
- Medir y modelar la geometría del manipulador.
- Implementar movimientos individuales, simultáneos, secuenciales e interpolados.
- Aplicar cinemática directa e inversa.
- Programar trayectorias, repetición de poses y tareas artísticas con el robot.

## 🧰 Recursos utilizados

- **Sistema operativo:** Ubuntu 26.04 LTS.
- **Middleware:** ROS 2 Lyrical Luth, `robot_state_publisher`, `xacro`, `tf2_ros`, RViz2.
- **Lenguaje:** Python 3 (`rclpy`, `numpy`, `matplotlib`, `PyYAML`), DynamixelSDK.
- **Robot:** Phantom X Pincher X100 con servomotores DYNAMIXEL (AX-12A por defecto; también XL430), adaptador U2D2/USB2Dynamixel y fuente.
- **Paquetes base (LabSIR):** `pincher_control` y `pincher_description`, tomados de la guía *PhantomX Pincher X100 con ROS 2 Lyrical* [1], con las ocho mallas STL del repositorio; a `pincher_control` solo se le agregó el parámetro `joint_offsets_deg`.
- **Paquete propio:** `pincher_lab05` (ament_python), con todas las actividades.

| Carpeta | Contenido |
|---|---|
| [`ros2_ws/src/pincher_lab05/`](ros2_ws/src/pincher_lab05/) | Paquete del laboratorio: cinemática, cliente del robot, un ejecutable por actividad, *launch*, RViz y archivos YAML de configuración |
| [`ros2_ws/src/pincher_control/`](ros2_ws/src/pincher_control/) | Controlador DYNAMIXEL del LabSIR (`/pincher/command` → servos, servos → `/joint_states`), con un único cambio: el parámetro `joint_offsets_deg` (desfase por articulación, 0 por defecto) |
| [`ros2_ws/src/pincher_description/`](ros2_ws/src/pincher_description/) | Xacro, mallas STL y configuración de RViz del LabSIR |
| [`media/img/`](media/img/) | Capturas de RViz, diagrama de dimensiones, marcos DH, pinza y plano de planta |
| [`media/graficas/`](media/graficas/) | Gráficas de calibración, movimientos, interpolación, sinusoide, trazado y coreografía |
| [`datos_simulacion/`](datos_simulacion/) | CSV y YAML generados por los programas en modo sin hardware |
| [`media/fotos/`](media/fotos/) | Fotos tomadas durante las pruebas en el LabSIR |
| [`guia/`](guia/) | Guía del laboratorio |

> **Estado de las evidencias.** Todo el código se ejecutó de principio a fin en **modo sin hardware** (`use_hardware:=false`), donde el controlador del LabSIR publica en `/joint_states` la posición pedida cuantizada a la resolución del AX-12A (0,29°); las gráficas y tablas marcadas como *simulación* salen de ahí. En el LabSIR se corrieron los mismos comandos con el robot real (`use_hardware:=true`, sin el motor 4 y con el desfase del codo): el **video** de la sección de evidencias, en YouTube, es de esas pruebas.

> **Motor 4 (muñeca) fuera de servicio.** El servo de la muñeca responde en el bus cuando está quieto, pero al pedirle que se mueva da un tirón y deja de contestar (`[ID:004] TIME OUT` en el Dynamixel Wizard), así que el laboratorio se corre **sin moverlo**: `lab05.launch.py` (argumento `sin_muneca`, por defecto `true`) deja el ID 4 fuera de la lista del controlador, y el nodo `muneca_fija` publica la muñeca fija en `/joint_states` para que RViz y la cinemática sigan teniendo las cinco articulaciones. En [`limites.yaml`](ros2_ws/src/pincher_lab05/config/limites.yaml), `fijas_deg: {wrist: 0.0}` hace que el cliente imponga ese valor en todo lo que se envía, que la calibración, el movimiento individual y la sinusoide la salten, y que la cinemática inversa resuelva un brazo de tres grados de libertad (base, hombro y codo). Antes de trabajar, con la fuente apagada, se lleva la muñeca a mano a su posición central (cuenta 512, pinza alineada con el antebrazo) y se comprueba con `ros2 run pincher_lab05 leer_muneca`, que lee la posición del servo sin activar el torque (`--apagar-torque` lo apaga si quedó activo, `--guardar` escribe el ángulo leído en `fijas_deg` si no se puede centrar). Para volver a usarla: `sin_muneca:=false` y borrar `fijas_deg` del YAML.

> **Codo (motor 3) montado a 90° del modelo.** En el robot del LabSIR el motor 3 está acoplado de modo que en su centro (cuenta 512) el antebrazo queda **recto hacia arriba**, mientras que en el URDF y en la tabla DH `elbow = 0` es el antebrazo horizontal (brazo en L). El URDF no se cambió: el controlador recibe un desfase por articulación (`joint_offsets_deg`, parámetro agregado a `control_servo`, 0 por defecto) y `lab05.launch.py` le pasa `desfase_codo:=-90.0`. Así `/joint_states` y `/pincher/command` quedan en el marco del modelo (RViz coincide con el robot) y al motor 3 le llegan 90° más. Con el desfase, los topes medidos del codo quedan en −232,5° / +58,1° del modelo: el codo solo se dobla hacia abajo 58° más allá de la L, lo que concuerda con la autocolisión de las mallas (+81°). HOME del laboratorio (todo en 0°) es el brazo en L; el HOME del controlador (`/pincher/home`, todas las cuentas en 512) es el brazo recto.

## 📝 Desarrollo

### 1. Preparación

#### 1.1 Workspace

```bash
source /opt/ros/lyrical/setup.bash
sudo apt install ros-lyrical-dynamixel-sdk ros-lyrical-xacro ros-lyrical-tf2-tools python3-tk
cd ros2_ws
colcon build --symlink-install
source install/setup.bash
```

Con `--symlink-install` los YAML de `config/` quedan enlazados, de modo que lo que escriben los programas (límites medidos, calibración, poses) cae directamente en `src/pincher_lab05/config/`.

#### 1.2 Arranque del sistema

```bash
# Sin robot (verificación en RViz)
ros2 launch pincher_lab05 lab05.launch.py

# Con el robot (AX-12A en /dev/ttyUSB0), sin el motor 4
ros2 launch pincher_lab05 lab05.launch.py use_hardware:=true motor_model:=ax12a port:=/dev/ttyUSB0 moving_speed:=150

# Si el motor 4 vuelve a funcionar (y se borra fijas_deg de limites.yaml)
ros2 launch pincher_lab05 lab05.launch.py use_hardware:=true sin_muneca:=false
```

`lab05.launch.py` levanta `robot_state_publisher` con el Xacro del LabSIR, el controlador `pincher_control/control_servo` con su YAML (`ax12a.yaml` o `xl430.yaml`), el marco estático `tcp`, el nodo `rastro_tcp` (dibuja en RViz el recorrido de la pluma) y RViz con [`lab05.rviz`](ros2_ws/src/pincher_lab05/rviz/lab05.rviz). La GUI del LabSIR se puede abrir con `start_gui:=true`.

Los programas de cada actividad se corren en otra terminal **desde la raíz de este repositorio**, así sus datos quedan en `datos/<actividad>/` (otra carpeta con `LAB05_DATOS=/ruta`).

#### 1.3 Actividad 1: preparación del robot

1. Robot en posición segura (recogido, `q = 0`), base fija, volumen de trabajo despejado y corte físico de la fuente a la mano.
2. Revisar el cableado DYNAMIXEL con la fuente apagada; nunca conectar ni desconectar con el bus energizado.
3. Detectar el puerto y los IDs: `ls /dev/ttyUSB*` y `ros2 run pincher_control scan_dynamixel` (sección 16 de [1]).
4. Energizar, lanzar `lab05.launch.py use_hardware:=true` con `moving_speed` bajo y comprobar que el modelo de RViz coincide con la postura física antes de mover nada.

### 2. Implementación

#### 2.1 Arquitectura

```mermaid
flowchart LR
    subgraph LabSIR
        CS[pincher_controller<br/>control_servo]
        RSP[robot_state_publisher]
    end
    subgraph pincher_lab05
        P[ejecutable de la actividad<br/>Pincher · cliente.py]
        R[lab05_rastro]
    end
    P -- "/pincher/command<br/>JointState [rad]" --> CS
    P -- "/pincher/profile_velocity" --> CS
    P -. "/pincher/torque_enable<br/>/pincher/software_stop" .-> CS
    CS -- "/joint_states" --> P
    CS -- "/joint_states" --> RSP
    CS -- "/joint_states" --> R
    RSP -- "/tf" --> RV[RViz2]
    R -- "/lab05/marcadores" --> RV
    P -. "/lab05/pluma" .-> R
    DX[(Servos<br/>DYNAMIXEL)] <--> CS
```

Todas las actividades comparten [`cliente.py`](ros2_ws/src/pincher_lab05/pincher_lab05/cliente.py): un nodo `Pincher` que gira en un hilo propio y ofrece `enviar`, `mover` (interpolación a 50 Hz), `mover_articulacion`, `secuencial`, `reproducir` (cualquier trayectoria muestreada), `torque`, `parada` y un `Registro` que guarda lo deseado y lo medido con marca de tiempo. **Ningún valor llega a `/pincher/command` sin pasar por la verificación de seguridad**: límites articulares seguros ([`limites.yaml`](ros2_ws/src/pincher_lab05/config/limites.yaml)) y altura mínima del codo, la muñeca y el TCP sobre la mesa (cinemática directa, `z ≥ 10 mm`). Una trayectoria se revisa completa antes del primer punto; si algo falla, el programa avisa y el robot no se mueve. `Ctrl+C` deja el robot sosteniendo la posición en la que está.

#### 2.2 Diagrama de flujo de las acciones del robot

```mermaid
flowchart TD
    A([Inicio]) --> B[Lanzar lab05.launch.py<br/>y verificar RViz = robot]
    B --> C{¿Llega /joint_states?}
    C -- No --> X1[Revisar puerto, IDs y fuente] --> B
    C -- Sí --> D[Ir a HOME con trayectoria quíntica]
    D --> E[Leer la tarea: articulares, cartesianas,<br/>poses YAML o coreografía]
    E --> F{¿Cartesiana?}
    F -- Sí --> G[Cinemática inversa:<br/>4 soluciones, filtrar límites y altura,<br/>elegir la más cercana]
    G --> H{¿Hay solución válida?}
    H -- No --> X2[Informar: no alcanzable<br/>o fuera de límites] --> E
    F -- No --> I[Interpolar a 50 Hz]
    H -- Sí --> I
    I --> J{¿Toda la trayectoria<br/>dentro de límites y sobre la mesa?}
    J -- No --> X3[Rechazar y explicar el motivo] --> E
    J -- Sí --> K[Publicar punto a punto en /pincher/command<br/>y registrar deseado/medido]
    K --> L{¿Parada: x / Ctrl+C?}
    L -- Sí --> M[Sostener la posición medida]
    L -- No --> N{¿Quedan tareas?}
    N -- Sí --> E
    N -- No --> O[Volver a HOME y guardar CSV, YAML y gráficas]
    M --> O
    O --> Z([Fin])
```

#### 2.3 Ejecutables

| Actividad | Comando | Qué hace |
|---|---|---|
| 4 | `ros2 run pincher_lab05 individual [--demo]` | Elegir articulación y ángulo (`2 30`); `--demo`: tres posiciones por articulación y regreso a la referencia |
| 5 | `ros2 run pincher_lab05 calibracion [--aplicar]` | Cinco posiciones por articulación, error, ajuste lineal y corrección de cero |
| 6 | `ros2 run pincher_lab05 limites [--manual]` | Búsqueda de topes con teclado (o a mano con torque apagado) y escritura de `limites.yaml` |
| 7 | `ros2 run pincher_lab05 simultaneo [--solo-revisar]` | Las cinco configuraciones con todas las articulaciones a la vez |
| 8 | `ros2 run pincher_lab05 secuencial --config N` | La configuración N en orden base → pinza, y comparación con el simultáneo |
| 9 | `ros2 run pincher_lab05 interpolacion` | Lineal, cúbica y quíntica entre dos configuraciones alejadas |
| 10 | `ros2 run pincher_lab05 sinusoidal --articulacion waist` | 2 amplitudes × 2 frecuencias, error máximo y RMSE |
| 11 | `ros2 run pincher_lab05 directa [q1 q2 q3 q4]` | Tabla DH, cinemática directa y comparación con el TF de RViz |
| 12 | `ros2 run pincher_lab05 inversa [x y z θ …] [--ejecutar]` | Todas las soluciones, codo arriba/abajo, descarte y ejecución de la más cercana |
| 13 | `ros2 run pincher_lab05 ensenanza [--reproducir]` | Modo enseñanza con teclado, poses con nombre en YAML |
| 14 | `ros2 run pincher_lab05 trazado {triangulo,cuadrado,circulo,iniciales}` | Figura por puntos cartesianos resuelta con cinemática inversa |
| 15 | `ros2 run pincher_lab05 coreografia [--tap] [--revisar]` | Coreografía sincronizada con la canción |

#### 2.4 Actividad 2: motores y articulaciones

Los IDs, el sentido y la referencia salen de la configuración del LabSIR (`dxl_ids: [1, 2, 3, 4, 5]`, `joint_signs: [1, -1, -1, -1, 1]`, centro 512) y del Xacro. Los sentidos son los de la convención ROS (los que ve RViz). **Hay que confirmarlos en el robot asignado**: mover cada articulación con `individual` a +20° y anotar hacia dónde va.

| Articulación | ID | Referencia (q = 0, 512 en AX-12A) | Sentido positivo | Función | Verificado |
|---|---|---|---|---|---|
| Base (`waist`) | 1 | Brazo apuntando a +x₀ | Antihorario visto desde arriba (+z₀) | Orienta el plano del brazo | ☐ |
| Hombro (`shoulder`) | 2 | Brazo vertical (con el desfase de 31,5 mm) | Inclina el brazo hacia adelante y abajo | Alcance y altura | ☐ |
| Codo (`elbow`) | 3 | Antebrazo horizontal | Baja el antebrazo | Alcance y altura | ☐ |
| Muñeca (`wrist`) | 4 | Pinza alineada con el antebrazo | Baja la pinza (cabeceo +) | Orientación θ de la herramienta | ☐ |
| Pinza (`gripper`) | 5 | Dedos separados 21 mm | Abre | Sujeción | ☐ |

Los motores de hombro, codo y muñeca están montados invertidos respecto a la convención del modelo; por eso su `joint_sign` es −1 y el controlador lo compensa.

#### 2.5 Actividad 3: medición del robot

Las dimensiones se obtuvieron con la **alternativa 2 de la guía (archivos STL)**: se ubicaron las ocho mallas en sus marcos con el árbol cinemático del Xacro, en la configuración `q = 0`, y se midieron distancias entre ejes y extremos.

| Magnitud | Valor [mm] |
|---|---|
| Altura de la base (pieza fija) | 52,6 |
| Altura del eje del hombro sobre la mesa (d₁) | 89,45 |
| Hombro → codo: vertical (L₂) / horizontal (Lm) | 101,0 / 31,5 |
| Hombro → codo, distancia entre ejes (Le) | 105,80 (γ = 72,68°) |
| Codo → muñeca (L₃) | 101,0 |
| Muñeca → TCP (centro de agarre, L₄) | 119,0 |
| Muñeca → punta de los dedos | 129,2 |
| Pinza: barra / dedo (largo × ancho × alto) | 103,5 de ancho / 55,3 × 16 × 29 |
| Pinza: carrera de apertura | 0 – 48 |

<p align="center"><img src="media/img/dimensiones.png" width="90%"><br><img src="media/img/pinza.png" width="60%"></p>

#### 2.6 Actividad 4: movimiento individual

`individual` acepta `<número> <ángulo>` (por ejemplo `3 -40` mueve el codo a −40°), `h` para HOME y `q` para salir. Cada orden es una trayectoria quíntica cuya duración sale de la velocidad máxima configurada (45°/s). Con `--demo` recorre el 50 %, −50 % y 90 % del rango seguro (en ese orden) de cada articulación y la devuelve a la referencia. Si un valor llevaría el brazo contra la mesa, lo rechaza, lo reduce a la mitad e informa el motivo:

```text
[shoulder] límites seguros [-135, 111] → 55.5°, -67.5°, 99.9°
  55.5° rechazado (el brazo baja a z = 6 mm (mínimo 10 mm)); se prueba 27.8°
```

#### 2.7 Actividad 5: calibración de cero y error articular

Para cada articulación (las demás en HOME) se busca el intervalo factible (límites y altura), se reparten cinco posiciones en el 80 % de ese intervalo, se espera el asentamiento y se promedia la lectura durante 0,5 s. Con los cinco pares se calcula

$$e_q = q_{deseado} - q_{medido},\qquad |e_q|_{max},\qquad \bar e_q,\qquad q_{medido} \approx k\,q_{deseado} + b .$$

El **desplazamiento de cero** es $b$ (la lectura cuando se pide 0) y $k$ la ganancia. Con `--aplicar` se escribe [`calibracion.yaml`](ros2_ws/src/pincher_lab05/config/calibracion.yaml) y desde entonces el cliente envía $q_{cmd} = (q_{deseado} - b)/k$, de forma que la posición alcanzada coincida con la pedida.

#### 2.8 Actividad 6: límites seguros

`limites` mueve la articulación elegida en pasos de 0,5–10° (sin los límites blandos, pero con el recorrido del servo y la altura sobre la mesa) para acercarse con cuidado a cada tope mecánico. `i`/`s` registran el tope inferior/superior, `m` fija el margen y `g` guarda. El límite seguro es el tope menos el margen, y el cliente rechaza cualquier valor fuera de él. La opción `--manual` apaga el torque para llevar cada articulación a mano (hay que sostener el brazo, porque cae por gravedad; al reactivar el torque el servo vuelve a su última meta, HOME).

Los topes se midieron en el LabSIR moviendo cada articulación hasta su extremo y leyendo la posición del servo en cuentas del AX-12A (0–1023 para 300°, 512 = HOME). Se pasan al ángulo de la articulación con el mismo convenio del controlador, $q = s\,(c - 512)\cdot 300/1023$, con los signos `joint_signs` = [1, −1, −1, −1, 1]. En la pinza, la cuenta 0 es cerrada y 512 abierta, así que HOME (0°) es la pinza abierta y cerrar es ir hacia ángulos negativos.

| Articulación | Cuentas medidas | Topes [°] | Margen | Límite seguro [°] |
|---|---|---|---|---|
| Base | 0 – 1023 | −150,1 / 149,9 | 15° | −135,1 / 134,9 |
| Hombro | 135 – 927 | −121,7 / 110,6 | 15° | −106,7 / 95,6 |
| Codo | 7 – 998 | −232,5 / 58,1 (con el desfase de −90°) | 15° | −217,5 / 43,1 |
| Muñeca | 160 – 865 | −103,5 / 103,2 | 15° | −88,5 / 88,2 (hoy fija en 0°: motor 4 fuera de servicio) |
| Pinza | 0 – 512 | −150,1 / 0 (cerrada / abierta) | 0° | −150,1 / 0 |

La pinza no lleva margen porque sus dos extremos son posiciones de trabajo (dedos juntos y apertura máxima), no choques del mecanismo. Frente al modelo STL, el codo real se dobla hacia abajo hasta +58° (el modelo choca en +81°) y la muñeca llega a ±103° (frente a ±150°). Los valores están en [`limites.yaml`](ros2_ws/src/pincher_lab05/config/limites.yaml), junto con las cuentas originales.

#### 2.9 Actividad 7: movimiento simultáneo

Cada configuración se alcanza con una única trayectoria quíntica en la que las cinco articulaciones empiezan y terminan a la vez. Antes de mover, `simultaneo` revisa las cinco configuraciones de [`configuraciones.yaml`](ros2_ws/src/pincher_lab05/config/configuraciones.yaml):

```text
  1. [0.0, 0.0, 0.0, 0.0, 0.0] → TCP (252, -0, 190) mm  OK
  2. [25.0, 25.0, 20.0, 0.0, 0.0] → TCP (206, 96, 12) mm  OK
  3. [-35.0, 35.0, -30.0, 0.0, 0.0] → TCP (248, -174, 135) mm  OK
  4. [85.0, -20.0, 40.0, 0.0, 0.0] → TCP (18, 201, 120) mm  OK
  5. [80.0, -35.0, 40.0, 0.0, 0.0] → TCP (32, 184, 171) mm  OK
```

Sin el motor 4 la muñeca de las cinco configuraciones pasó a 0° (antes −20°, 30°, 25° y −45°), y en la 4 y la 5 el codo bajó de 55° a 40° porque el codo real no pasa de 43° seguros. Las cinco quedan dentro de los límites; la más comprometida es la 2, con el TCP a 12 mm de la mesa.

#### 2.10 Actividad 8: movimiento secuencial

`secuencial --config N` va de HOME a la configuración N dos veces, primero simultáneo y luego articulación por articulación (base, hombro, codo, muñeca, pinza), registra ambos casos y compara tiempo, longitud del camino del TCP (por cinemática directa) y suavidad (jerk RMS del TCP).

#### 2.11 Actividad 9: interpolación

Con $\tau = t/T$ y $q(t) = q_0 + (q_f - q_0)\,s(\tau)$:

| Método | $s(\tau)$ | Condiciones en los extremos |
|---|---|---|
| Lineal | $\tau$ | Solo posición (velocidad discontinua) |
| Cúbica | $3\tau^2 - 2\tau^3$ | Posición y velocidad nula |
| Quíntica | $10\tau^3 - 15\tau^4 + 6\tau^5$ | Posición, velocidad y aceleración nulas |

`interpolacion` mueve el robot entre `(−60, −30, 40, −40, −30)` y `(60, 30, −30, 50, 40)` en 4 s con cada método y grafica q, q̇ y q̈. Todos los movimientos del laboratorio usan la quíntica por defecto.

#### 2.12 Actividad 10: trayectoria sinusoidal

$q(t) = q_0 + A\sin(2\pi f t)$ en la base, con $A \in \{15°, 30°\}$, $f \in \{0{,}2;\ 0{,}5\}$ Hz y tres ciclos. Se publica a 50 Hz; la lectura de `/joint_states` (20 Hz) se compara con la referencia interpolada en el mismo instante para calcular $|e|_{max}$ y $\text{RMSE} = \sqrt{\overline{e^2}}$.

#### 2.13 Actividad 11: cinemática directa

Parámetros DH estándar. Las variables $q_i$ son exactamente las de `/joint_states`, de modo que la cinemática se puede comparar directamente con RViz:

| i | θᵢ | dᵢ [mm] | aᵢ [mm] | αᵢ |
|---|---|---|---|---|
| 1 | q₁ | 89,45 | 0 | −90° |
| 2 | q₂ − 72,68° | 0 | 105,80 | 0° |
| 3 | q₃ + 72,68° | 0 | 101,00 | 0° |
| 4 | q₄ | 0 | 119,00 | 0° |

con $L_e = \sqrt{L_2^2 + L_m^2}$ y $\gamma = \operatorname{atan2}(L_2, L_m) = 72{,}68°$ por el desfase del brazo. El TCP se define como $T_{tcp} = A_1A_2A_3A_4\,R_x(90°)$: su eje x apunta en la dirección de aproximación y su z hacia "arriba" de la pinza, de modo que en la postura de referencia el RPY no es singular. Se publica en TF como el marco `tcp` (hijo de `link4`). Resulta

$$r = L_e\cos(\gamma - q_2) + L_3\cos(q_2+q_3) + L_4\cos(q_2+q_3+q_4)$$
$$x = r\cos q_1,\quad y = r\sin q_1,\quad z = d_1 + L_e\sin(\gamma - q_2) - L_3\sin(q_2+q_3) - L_4\sin(q_2+q_3+q_4)$$
$$(roll,\ pitch,\ yaw) = (0,\ q_2+q_3+q_4,\ q_1)$$

La cinemática se validó contra el árbol del Xacro en 500 configuraciones aleatorias, con error máximo de $10^{-16}$ m en posición y orientación.

<p align="center"><img src="media/img/dh_marcos.png" width="75%"></p>

#### 2.14 Actividad 12: cinemática inversa

Entrada $(x, y, z, \theta)$, con θ la inclinación de la herramienta respecto a la horizontal, medida en el plano vertical que contiene al punto (θ = 90° es vertical hacia abajo). Por desacople de la muñeca:

$$q_1 = \operatorname{atan2}(y, x),\quad r = \sqrt{x^2+y^2},\quad r_w = r - L_4\cos\theta,\quad z_w = z - d_1 + L_4\sin\theta$$
$$\cos\delta = \frac{r_w^2 + z_w^2 - L_e^2 - L_3^2}{2L_eL_3},\qquad \delta = \pm\arccos(\cdot)$$
$$\varphi_1 = \operatorname{atan2}(z_w, r_w) - \operatorname{atan2}(L_3\sin\delta,\ L_e + L_3\cos\delta)$$
$$q_2 = \gamma - \varphi_1,\qquad q_3 = -\delta - \gamma,\qquad q_4 = \theta - q_2 - q_3$$

Los dos signos de δ son **codo arriba / codo abajo** (se clasifican por la posición real del codo respecto a la recta hombro–muñeca). Además existe la **rama trasera** $q_1 + \pi$, con $r \to -r$ y $\theta \to \pi - \theta$, por lo que hay hasta **cuatro soluciones**. El programa calcula todas, descarta las que violan límites o bajan de la altura mínima (explica por qué), informa *no alcanzable* si $|\cos\delta| > 1$ y ejecuta la válida más cercana a la configuración actual. En 2000 configuraciones aleatorias la configuración original siempre estuvo entre las cuatro soluciones (error de $5\cdot10^{-13}$).

#### 2.15 Actividad 13: enseñanza y repetición

| Tecla | Acción |
|---|---|
| `1`–`5`, `a`/`d`, `-`/`+` | Elegir articulación, moverla, ajustar el paso |
| `g` | Guardar la configuración **medida** con un nombre |
| `l` / `b` | Listar / borrar la última |
| `t` | Tiempo de transición entre poses |
| `r` | Reproducir en orden (en un hilo aparte) |
| `x` | **Detener** la reproducción (el robot sostiene donde está) |
| `w` / `q` | Escribir el YAML / salir |

Las poses quedan en [`poses.yaml`](ros2_ws/src/pincher_lab05/config/poses.yaml) (`tiempo_transicion_s` y lista de `{nombre, q_deg}`). `ensenanza --reproducir [--tiempo T]` las reproduce sin entrar al modo de enseñanza. Si hay menos de ocho poses, el programa avisa.

#### 2.16 Actividad 14: trazado

La figura se define en un plano horizontal (`--z`, por defecto 30 mm). Los segmentos se densifican al paso que da la velocidad cartesiana (25 mm/s a 50 Hz → 0,5 mm), cada punto se resuelve por cinemática inversa partiendo de la solución anterior, y entre trazos se levanta la pluma 25 mm. Todo el plan se resuelve **antes** de mover el robot. Con la muñeca operativa la herramienta iría vertical (θ = 90°); **con la muñeca fija en 0°** la inclinación no se puede elegir, y como el codo real no se dobla más de 43° hacia abajo, el brazo no puede recogerse: el TCP solo alcanza de unos 190 a 320 mm del eje de la base a 30 mm de altura. Por eso las figuras se centran en x = 250 mm (caben entre 225 y 270 mm). Figuras: `triangulo`, `cuadrado`, `circulo` (36 puntos) e `iniciales --texto DJ` (fuente de trazos propia: A, D, J, R, S, T, Z). Con un marcador real se indica su longitud más allá del TCP con `--herramienta <mm>`. En RViz, `rastro_tcp` dibuja en rojo lo que traza la punta mientras la pluma está abajo, y en azul el objetivo.

#### 2.17 Actividad 15: coreografía

Canción: **Opción 2, *PEDRO* (Raffaella Carrà, Jaxomy, Agatino Romero)** [6]. La coreografía está en [`coreografia.yaml`](ros2_ws/src/pincher_lab05/config/coreografia.yaml), **escrita en tiempos musicales**: 17 poses con nombre y 71 pasos `[tiempo, pose]`. Así, sincronizarla con la grabación real se reduce a dos números: `bpm` (se mide con `coreografia --tap`, tocando la barra espaciadora al ritmo) e `inicio_s` (segundos desde *play* hasta el primer tiempo). Entre pasos se interpola con quínticas.

| Tiempos | Sección | Movimiento |
|---|---|---|
| 0–16 | Intro | Se despierta desde HOME y cabecea arriba/abajo |
| 18–48 | «Pedro, Pedro, Pedro…» | Vaivén de la base ±25° cada 2 tiempos con aplauso de la pinza |
| 52–63 | Puente | Giro amplio de la base −90° → +90° |
| 65–96 | Coro | «Bombeo» de hombro y codo en cada tiempo, cambiando de lado cada 2 |
| 98–112 | Ola | Ola de base, hombro y codo de −60° a 60° y de vuelta (la muñeca queda fija) |
| 114–122 | Final | Reverencia y regreso a HOME |

Duración ≈ 57,7 s a 128 BPM (mínimo pedido: 45 s). Usa las cinco articulaciones, empieza y termina en HOME (con la pinza abierta, que es su tope: en el baile la pinza solo cierra, entre −20° y −45°), y el programa verifica la trayectoria completa contra los límites y la mesa antes de arrancar. Las velocidades pico quedan en ≤ 120°/s; con AX-12A conviene lanzar con `moving_speed:=250` (≈ 165°/s) para que el servo no se quede atrás. Ejecución: `coreografia` → Enter → cuenta regresiva de 3 s → *play* en «¡PLAY!». Durante el baile, `x` lo detiene.

### 3. Resultados

> Todo lo de esta sección es **simulación** (`use_hardware:=false`). Las cifras del robot real se obtienen en el LabSIR con los mismos comandos y reemplazan estas.

#### 3.1 Posiciones en RViz (Actividades 7 y 11)

| C1 | C2 | C3 |
|---|---|---|
| <img src="media/img/config_1.png" width="100%"> | <img src="media/img/config_2.png" width="100%"> | <img src="media/img/config_3.png" width="100%"> |
| **C4** | **C5** | **Rastro: iniciales «DJ»** |
| <img src="media/img/config_4.png" width="100%"> | <img src="media/img/config_5.png" width="100%"> | <img src="media/img/trazado_iniciales.png" width="100%"> |

Cinemática directa (DH, con la `q` medida) frente al marco `tcp` del TF que usa RViz:

| Config. | q medida [°] | x, y, z [mm] (DH) | roll, pitch, yaw [°] | \|Δp\| DH vs. RViz |
|---|---|---|---|---|
| 1 | (0; 0; 0; 0) | (251,5; 0,0; 190,5) | (0; 0; 0) | 0,000 mm |
| 2 | (24,9; 24,9; 19,9; −19,9) | (227,3; 105,6; 46,4) | (0; 24,9; 24,9) | 0,000 mm |
| 3 | (−34,9; 34,9; −29,9; 29,9) | (231,2; −161,2; 77,4) | (0; 34,9; −34,9) | 0,000 mm |
| 4 | (85,0; −19,9; 55,1; 24,9) | (11,8; 136,5; 33,8) | (0; 60,1; 85,0) | 0,000 mm |
| 5 | (80,1; −34,9; 55,1; −44,9) | (29,5; 168,4; 205,0) | (0; −24,6; 80,1) | 0,000 mm |

La `q` medida difiere de la pedida en ≤ 0,15° por la cuantización del AX-12A (300°/1024).

#### 3.2 Cinemática inversa (Actividad 12)

```text
Objetivo: x=120 y=-150 z=150 mm, θ=0°
  ★ frontal  codo arriba  q = [-51.3, -27.1, 52.7, -25.6]  válida
    frontal  codo abajo   q = [-51.3, 93.2, 161.9, 104.9]  descartada: elbow = 161.9° fuera de [-135, 66]
    trasera  codo abajo   q = [128.7, -127.8, 52.7, -104.9]  válida
    trasera  codo arriba  q = [128.7, -7.5, 161.9, 25.6]  descartada: elbow = 161.9° fuera de [-135, 66]

Objetivo: x=180 y=60 z=30 mm, θ=90°
  ★ frontal  codo arriba  q = [18.4, 39.7, -40.8, 91.1]  válida
    frontal  codo abajo   q = [18.4, 70.8, -104.5, 123.7]  válida
    trasera  codo abajo   q = [-161.6, -105.4, -40.8, -123.7]  descartada: waist = -161.6° fuera de [-135, 135]
    trasera  codo arriba  q = [-161.6, -74.3, -104.5, -91.1]  descartada: waist = -161.6° fuera de [-135, 135]

Objetivo: x=350 y=0 z=100 mm, θ=0°
  NO ALCANZABLE: el punto está fuera del espacio de trabajo para esa orientación.
```

Se probaron seis objetivos (los cinco alcanzables más uno fuera de alcance). La salida completa se obtiene con `ros2 run pincher_lab05 inversa`.

#### 3.3 Calibración (Actividad 5)

<p align="center"><img src="media/graficas/sim_calibracion_calibracion.png" width="100%"></p>

En simulación $|e_q|_{max} \le 0{,}13°$, $k \approx 0{,}999$ y $b \approx 0°$: solo aparece la cuantización del servo, como era de esperar. En el robot real aparecerán el error por carga gravitacional (hombro y codo), la zona muerta del AX-12A y el desfase de montaje de los cuernos.

#### 3.4 Simultáneo vs. secuencial (Actividades 7 y 8, configuración 2)

| Modo | Tiempo [s] | Camino del TCP [mm] | Distancia recta [mm] | Jerk RMS del TCP [m/s³] |
|---|---|---|---|---|
| Simultáneo | 1,05 | 185,1 | 180,8 | 7,75 |
| Secuencial | 6,61 | 346,3 | 180,8 | 5,22 |

<p align="center"><img src="media/graficas/sim_secuencial_tcp_3d.png" width="55%"><img src="media/graficas/sim_simultaneo_simultaneo.png" width="44%"></p>

#### 3.5 Interpolación (Actividad 9)

| Método | q̇ máx [°/s] | q̈ máx [°/s²] | q̈ en t = 0 [°/s²] |
|---|---|---|---|
| Lineal | 30,0 | ∞ (salto de velocidad 0 → 30°/s) | ∞ |
| Cúbica | 45,0 | 45,0 | 45,0 (salto) |
| Quíntica | 56,3 | 43,3 | 0 |

<p align="center"><img src="media/graficas/sim_interpolacion_comparacion.png" width="70%"></p>

#### 3.6 Sinusoide en la base (Actividad 10)

| Prueba | \|e\|máx [°] | RMSE [°] |
|---|---|---|
| A = 15°, f = 0,2 Hz | 0,48 | 0,21 |
| A = 15°, f = 0,5 Hz | 1,13 | 0,59 |
| A = 30°, f = 0,2 Hz | 0,84 | 0,39 |
| A = 30°, f = 0,5 Hz | 2,20 | 1,15 |

<p align="center"><img src="media/graficas/sim_sinusoidal_A30_f0.5.png" width="70%"></p>

En simulación el error no viene del servo sino del retardo entre publicar y leer (lectura a 20 Hz): crece con $A\cdot f$, es decir, con la velocidad pico $2\pi A f$.

#### 3.7 Trazado (Actividad 14)

| Triángulo | Cuadrado | Círculo | Iniciales |
|---|---|---|---|
| <img src="media/graficas/sim_trazado_triangulo_planta.png" width="100%"> | <img src="media/graficas/sim_trazado_cuadrado_planta.png" width="100%"> | <img src="media/graficas/sim_trazado_circulo_planta.png" width="100%"> | <img src="media/graficas/sim_trazado_iniciales_planta.png" width="100%"> |

| RViz: triángulo | RViz: cuadrado | RViz: círculo |
|---|---|---|
| <img src="media/img/trazado_triangulo.png" width="100%"> | <img src="media/img/trazado_cuadrado.png" width="100%"> | <img src="media/img/trazado_circulo.png" width="100%"> |

#### 3.8 Coreografía (Actividad 15)

<p align="center"><img src="media/graficas/sim_coreografia_coreografia.png" width="80%"></p>

#### 3.9 Plano de planta

<p align="center"><img src="media/img/plano_planta.png" width="70%"></p>

El robot va al centro del puesto con x₀ hacia el frente. La zona de figuras (60 × 60 mm, centrada en x = 250 mm) cae dentro del anillo alcanzable con la muñeca fija y el codo real. El operador y el PC se ubican detrás de la base, en el sector al que la base no gira (|q₁| > 135°).

### 4. Análisis

- **Simultáneo vs. secuencial.** Hacia la misma configuración, el secuencial tardó 6,3 veces más (6,61 s frente a 1,05 s) y el TCP recorrió casi el doble (346 mm frente a 185 mm, con una recta de 181 mm): cada articulación mueve el TCP por separado y el camino queda en "escalera". El simultáneo, con todas las articulaciones sincronizadas en una sola quíntica, deja un camino casi recto en el espacio cartesiano, aunque no es una recta garantizada (la interpolación es articular). El secuencial da un jerk RMS menor porque cada tramo mueve una sola articulación y más despacio, pero se detiene cinco veces. Para recorrer libre de obstáculos conviene el simultáneo; el secuencial sirve para controlar qué articulación se mueve primero, por ejemplo subir antes de girar.
- **Interpolación.** La lineal tiene la velocidad pico más baja, pero arranca y frena con un salto de velocidad, es decir, aceleración teóricamente infinita: en el servo eso es un golpe al inicio y al final. La cúbica arranca con velocidad nula pero con un salto de aceleración (45°/s²). La quíntica tiene velocidad y aceleración nulas en ambos extremos, a cambio de un pico de velocidad 25 % mayor que la cúbica en el mismo tiempo. Por eso es la que usa todo el laboratorio.
- **Sinusoide.** El error crece con la velocidad pico $2\pi Af$: la prueba de 30° a 0,5 Hz (94°/s) duplica el RMSE de la de 15° a 0,5 Hz. En el robot real se suman la limitación de velocidad del servo (`moving_speed`) y la carga: si $2\pi Af$ supera la velocidad configurada, el servo recorta la amplitud y se atrasa.
- **Cinemática.** DH y TF coinciden en 0,000 mm porque ambos describen la misma geometría. La comparación útil con el robot real es entre la pose calculada con la `q` medida y la pose física observada, que incluye el error de cero de la Actividad 5.
- **Cinemática inversa y límites.** Con la muñeca fija en 0° la inversa queda con tres grados de libertad: la posición (x, y, z) determina la configuración y la inclinación θ de la herramienta deja de ser una entrada. Las soluciones de codo abajo y de la rama trasera se salen de los límites o meten el brazo en la mesa, y en la práctica sobrevive la frontal codo arriba. Como además el codo real solo se dobla 43° (seguros) más allá de la L, el alcance útil es un anillo de unos 190 a 320 mm, y el trazado se movió a x = 250 mm.

## 📷 Evidencias

- Capturas de RViz (configuraciones, trazado y coreografía): [`media/img/`](media/img/).
- Gráficas: [`media/graficas/`](media/graficas/). Datos crudos (CSV) y resúmenes (YAML): [`datos_simulacion/`](datos_simulacion/).
- Video del robot real en YouTube, con todas las actividades (inicia con la intro oficial de LabSIR [7]): **[enlace de YouTube]**

<p align="center"><img src="media/fotos/actividad04_terminal_individual.jpg" width="40%"><br><i>Actividad 4 con el robot real: cada orden con el ángulo pedido y el medido, los rechazos por límites seguros y la muñeca fija por el motor 4 dañado.</i></p>

## ✅ Conclusiones

### Daniel Alejandro Torres Sanabria

**[pendiente: conclusiones individuales]**

### Janpier Sebastian Zuñiga Ramos

**[pendiente: conclusiones individuales]**

## 📚 Referencias

1. LabSIR UN. *PhantomX Pincher X100 con ROS 2 Lyrical: control del robot real, interfaz gráfica y visualización en RViz*. GitHub. https://github.com/labsir-un/Robotica_2026-II_PhantomX_Pincher_X100_ROS2_Lyrical
2. LabSIR UN. *KIT Phantom X Pincher ROS 2*. GitHub. https://github.com/labsir-un/KIT_Phantom_X_Pincher_ROS2
3. LabSIR UN. *Modelos 3D del KIT Phantom Pincher X100*. GitHub. https://github.com/labsir-un/3DModels_KIT_Phantom_Pincher_X100
4. ROBOTIS. *AX-12/AX-12A e-Manual*. https://emanual.robotis.com/docs/en/dxl/ax/ax-12a/
5. Spong, M. W., Hutchinson, S., y Vidyasagar, M. *Robot Modeling and Control*, 2.ª ed. Wiley, 2020.
6. Raffaella Carrà, Jaxomy y Agatino Romero. *PEDRO* (remix). https://www.youtube.com/watch?v=OCZIzzQpJUw
7. LabSIR UN. Introducción oficial de los videos del laboratorio. https://drive.google.com/file/d/1wSxw7m7n5hXOtkc8C0H0lLAxTx3BqQSe/view?usp=sharing

</div>
