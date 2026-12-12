<div align="center">

<picture>
  <source srcset="https://imgur.com/5bYAzsb.png" media="(prefers-color-scheme: dark)">
  <source srcset="https://imgur.com/Os03JoE.png" media="(prefers-color-scheme: light)">
  <img src="https://imgur.com/Os03JoE.png" alt="Escudo Universidad Nacional de Colombia" width="320px">
</picture>

# Lab 04 - Robótica de Desarrollo: Intro a ROS 2 Lyrical Luth con Turtlesim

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

- Conocer y explicar los conceptos básicos de ROS 2: nodos, tópicos, servicios y mensajes.
- Usar los comandos fundamentales de Linux en Ubuntu 26.04 LTS para crear, compilar y ejecutar un workspace de ROS 2.
- Implementar en Python (`rclpy`) nodos propios que publiquen, se suscriban y llamen servicios.
- Controlar la tortuga de `turtlesim` desde el teclado sin usar `turtle_teleop_key`, con figuras, trayectorias automáticas y letras.
- Construir un sistema líder-seguidor con dos tortugas a partir de sus posiciones.
- Analizar la arquitectura de comunicación con `ros2 node`, `ros2 topic`, `ros2 service` y `rqt_graph`.

## 🧰 Recursos utilizados

- **Sistema operativo:** Ubuntu 26.04 LTS.
- **Middleware:** ROS 2 Lyrical Luth (`ros-lyrical-desktop`), simulador `turtlesim` y `rqt_graph`.
- **Lenguaje:** Python 3 con `rclpy`.
- **Paquete propio:** `my_turtle_controller` (ament_python), creado en el workspace de clase.
- **Evidencias adjuntas:**

| Carpeta | Contenido |
|---|---|
| [`ros2_ws/src/my_turtle_controller/`](ros2_ws/src/my_turtle_controller/) | Paquete de ROS 2: [`move_turtle.py`](ros2_ws/src/my_turtle_controller/my_turtle_controller/move_turtle.py), [`turtle_follower.py`](ros2_ws/src/my_turtle_controller/my_turtle_controller/turtle_follower.py) y [`lab04.launch.py`](ros2_ws/src/my_turtle_controller/launch/lab04.launch.py) |
| [`media/img/`](media/img/) | Capturas de turtlesim (manual, figuras, iniciales, automática con seguidor), GIF del líder-seguidor y `rqt_graph` |
| [`media/consola/`](media/consola/) | Salidas de los comandos de inspección y registros de los nodos |
| [`guia/`](guia/) | Guía del laboratorio |

## 📝 Desarrollo

### 1. Preparación

El workspace y el paquete se crearon como en el tutorial de turtlesim del LabSIR [3]:

```bash
mkdir -p ~/ros2_ws/src && cd ~/ros2_ws/src
ros2 pkg create my_turtle_controller --build-type ament_python --dependencies rclpy geometry_msgs
```

Al paquete se le agregaron las dependencias `turtlesim_msgs` (en Lyrical los mensajes y servicios de turtlesim viven en `turtlesim_msgs`, ya no en `turtlesim`) y `std_srvs` (servicio `/clear`), y dos ejecutables en `setup.py`:

```python
entry_points={
    'console_scripts': [
        'move_turtle = my_turtle_controller.move_turtle:main',
        'turtle_follower = my_turtle_controller.turtle_follower:main',
    ],
},
```

**Compilación y ejecución** (cada terminal con `source /opt/ros/lyrical/setup.bash`):

```bash
cd ros2_ws
colcon build --symlink-install
source install/setup.bash

# Terminal 1: simulador + nodo seguidor (crea turtle2)
ros2 launch my_turtle_controller lab04.launch.py

# Terminal 2: control por teclado (necesita la terminal, por eso no va en el launch)
ros2 run my_turtle_controller move_turtle
```

También pueden lanzarse por separado: `ros2 run turtlesim turtlesim_node`, `ros2 run my_turtle_controller turtle_follower` y `ros2 run my_turtle_controller move_turtle`.

### 2. Implementación

#### 2.1 Mapa de teclas

| Tecla | Acción |
|---|---|
| ↑ / ↓ | Avanzar / retroceder (2 m/s) |
| ← / → | Girar a la izquierda / derecha (2 rad/s) |
| `s` | Dibujar un cuadrado |
| `t` | Dibujar un triángulo equilátero |
| `r` | Reiniciar la posición de la tortuga y borrar el dibujo |
| `p` | Activar o desactivar el lápiz |
| `a` | Trayectoria automática sin salir de la ventana |
| `q` | Detener completamente el movimiento |
| `h` | Mostrar la ayuda |
| `Shift` + `D` `A` `T` `S` | Iniciales de **D**aniel **A**lejandro **T**orres **S**anabria |
| `Shift` + `J` `S` `Z` `R` | Iniciales de **J**anpier **S**ebastian **Z**uñiga **R**amos |
| `Ctrl` + `C` | Salida segura (detiene la tortuga y restaura la terminal) |

> **Decisión de diseño:** las iniciales del grupo incluyen las letras **A, T, S y R**, que la guía ya asigna a acciones (automática, triángulo, cuadrado y reinicio). Para no perder ninguna función, las acciones van en **minúscula** y las letras en **mayúscula** (`Shift` + letra). El lector de teclado distingue entre las dos porque recibe el carácter, no la tecla física.

#### 2.2 Control manual (`move_turtle.py`)

El nodo `move_turtle` publica `geometry_msgs/msg/Twist` en `/turtle1/cmd_vel`. El teclado se lee en un **hilo aparte** con la terminal en modo *cbreak* (`termios`/`tty`), así cada tecla llega sin esperar Enter. Las flechas llegan como la secuencia de escape `ESC [ A..D` y se traducen a `arriba`, `abajo`, `derecha` o `izquierda`. El hilo solo deja las teclas en una cola (`queue.Queue`); el **temporizador de control a 50 Hz** las saca y ejecuta la acción, de modo que todo lo que toca ROS ocurre en el hilo del executor.

Cada pulsación de flecha aplica la velocidad durante un pulso de 0,25 s. Si la flecha se mantiene, la repetición del teclado renueva el pulso y el movimiento es continuo; al soltarla, el nodo publica velocidad cero. Una flecha también cancela cualquier figura o trayectoria en curso.

#### 2.3 Acciones complementarias y trayectorias automáticas

Para que las funciones automáticas **no bloqueen el nodo**, ninguna usa `sleep`: cada acción arma una **cola de pasos** (`deque`) que el temporizador de control avanza un poco en cada ciclo. Hay cinco tipos de paso:

| Paso | Qué hace | Termina cuando |
|---|---|---|
| `velocidad` | Publica (v, ω) constantes | Pasa el tiempo indicado |
| `servicio` | Llama un servicio con `call_async` | Llega la respuesta (o tras 2 s, con error en el log) |
| `ir_a` | Gira en el sitio hacia un punto y luego avanza con control proporcional | Distancia < 3 cm |
| `orientar` | Gira en el sitio hasta un ángulo | Error < 0,02 rad |
| `automatica` | Recorrido libre que esquiva los bordes | Pasa la duración o se pulsa otra tecla |

Gracias a esto, mientras la tortuga dibuja el nodo sigue leyendo teclas: `q`, una flecha o cualquier otra acción interrumpen lo que esté en curso.

- **Cuadrado (`s`)** — en lazo abierto, como pide la guía, con velocidades y tiempos definidos: lado de 2 m a 1 m/s durante 2 s, y giros de 90° a π/2 rad/s durante 1 s.
- **Triángulo equilátero (`t`)** — lado de 2 m a 1 m/s durante 2 s; giros exteriores de 120° a 2π/3 rad/s durante 1 s.
- Antes de dibujar, el nodo calcula los vértices desde la pose actual y, si alguno queda fuera de la ventana (con 0,5 m de margen), no dibuja y avisa en el log.
- **Reinicio (`r`)** — levanta el lápiz, lleva la tortuga al centro (5,54; 5,54) mirando a +x con `/turtle1/teleport_absolute`, borra el dibujo con `/clear` y vuelve a bajar el lápiz. Se usa teletransporte y no `/reset` porque `/reset` también elimina a `turtle2`.
- **Lápiz (`p`)** — alterna el campo `off` de `/turtle1/set_pen` (blanco, ancho 3).
- **Trayectoria automática (`a`)** — durante 30 s la tortuga avanza a 2 m/s con una curva suave (0,25 rad/s). En cada ciclo calcula un punto **1 m por delante** de ella; si ese punto sale de la zona segura (1,2 m de margen a los bordes), baja a 0,6 m/s y gira hacia el centro con ω = 4·e_θ, donde e_θ es el error de rumbo hacia el centro. Así cambia de dirección antes de llegar al borde y nunca toca la pared.
- **Detener (`q`)** — vacía la cola, cancela el pulso manual y publica velocidad cero.

#### 2.4 Dibujo de letras personalizadas

Cada letra se define como una lista de **trazos**, y cada trazo como una lista de puntos en una caja unitaria. Esos puntos se escalan a una caja de 1,2 m × 2,0 m cuya esquina inferior izquierda es la posición de la tortuga:

```python
TRAZOS_LETRAS = {
    'D': [[(0, 0), (0, 1), (0.5, 1), (0.85, 0.85), (1, 0.5), (0.85, 0.15), (0.5, 0), (0, 0)]],
    'A': [[(0, 0), (0.5, 1), (1, 0)], [(0.25, 0.5), (0.75, 0.5)]],
    'T': [[(0, 1), (1, 1)], [(0.5, 1), (0.5, 0)]],
    ...
}
```

`dibujar_letra()` convierte los trazos en pasos `ir_a`: levanta el lápiz para ir al inicio de cada trazo, lo baja para recorrerlo y lo vuelve a levantar. Al terminar, la tortuga queda 0,5 m a la derecha de la letra, mirando a +x, y el lápiz vuelve al estado que tenía. A diferencia de las figuras, las letras usan **lazo cerrado** con `/turtle1/pose`: primero alinean el rumbo girando en el sitio (así no se dibujan arcos) y luego avanzan con v = 3·d (entre 0,5 y 3 m/s) y ω = 6·e_θ.

Si se pulsa una letra mientras otra se está dibujando, la nueva **se pone en cola** a continuación de la anterior, así que se puede escribir `DATS` seguido. Antes de aceptar una letra se verifica que quepa en la ventana.

#### 2.5 Sistema líder-seguidor (`turtle_follower.py`)

El nodo `turtle_follower` hace lo siguiente:
1. **Crea `turtle2`** con el servicio `/spawn` en (1, 1). Si el servicio no está listo, reintenta; si `turtle2` ya existe, lo registra y continúa.
2. **Se suscribe** a `/turtle1/pose` y `/turtle2/pose`.
3. **A 20 Hz calcula** la distancia d y el error de rumbo e_θ entre las dos tortugas:

$$d = \sqrt{(x_1-x_2)^2 + (y_1-y_2)^2}, \qquad e_\theta = \mathrm{atan2}(y_1-y_2,\ x_1-x_2) - \theta_2$$

4. **Publica en `/turtle2/cmd_vel`:**

$$v = \min\big(v_{max},\ k_v\,(d - d_{min})\big)\cdot\max(0, \cos e_\theta), \qquad \omega = \mathrm{sat}(k_\omega\, e_\theta)$$

con $k_v = 1{,}5$, $k_\omega = 6$, $v_{max} = 3$ m/s y $d_{min} = 1$ m. El factor $\cos e_\theta$ hace que `turtle2` primero se oriente y luego acelere, sin avanzar de lado. Por debajo de $d_{min}$, `turtle2` se queda quieta para no chocar con el líder.

5. **Recrea `turtle2`** si deja de recibir su pose durante 2 s, por ejemplo después de un `/reset`.

Las ganancias y nombres son parámetros de ROS (`kv`, `kw`, `v_max`, `w_max`, `distancia_minima`, `lider`, `seguidor`, `rastro`). Ejemplo, para que `turtle2` deje un rastro rojo:

```bash
ros2 run my_turtle_controller turtle_follower --ros-args -p rastro:=true
```

#### 2.6 Nodos, tópicos y servicios utilizados

| Elemento | Tipo | Quién publica / ofrece | Quién se suscribe / llama |
|---|---|---|---|
| `/turtle1/cmd_vel` | `geometry_msgs/msg/Twist` | `move_turtle` | `turtlesim` |
| `/turtle1/pose` | `turtlesim_msgs/msg/Pose` | `turtlesim` | `move_turtle`, `turtle_follower` |
| `/turtle2/cmd_vel` | `geometry_msgs/msg/Twist` | `turtle_follower` | `turtlesim` |
| `/turtle2/pose` | `turtlesim_msgs/msg/Pose` | `turtlesim` | `turtle_follower` |
| `/turtle1/set_pen` | `turtlesim_msgs/srv/SetPen` | `turtlesim` | `move_turtle` (`p`, letras, reinicio) |
| `/turtle1/teleport_absolute` | `turtlesim_msgs/srv/TeleportAbsolute` | `turtlesim` | `move_turtle` (`r`) |
| `/clear` | `std_srvs/srv/Empty` | `turtlesim` | `move_turtle` (`r`) |
| `/spawn` | `turtlesim_msgs/srv/Spawn` | `turtlesim` | `turtle_follower` |
| `/turtle2/set_pen` | `turtlesim_msgs/srv/SetPen` | `turtlesim` | `turtle_follower` |

**Manejo de errores básicos:**
- Antes de llamar un servicio se verifica que esté disponible y, si no, se informa en el log.
- Los pasos de servicio tienen un tiempo límite de 2 s.
- Las figuras y letras se rechazan si aún no llega `/turtle1/pose` o si se saldrían de la ventana.
- Si `stdin` no es una terminal, el nodo lo avisa en vez de fallar.
- Al cerrar con `Ctrl+C` se publica velocidad cero y se restaura la terminal. Para eso `rclpy` se inicia sin su manejador de señales (`SignalHandlerOptions.NO`): así el nodo alcanza a publicar el cero antes de apagarse.

#### 2.7 Diagrama de flujo

```mermaid
flowchart TD
    A([Inicio: ros2 run move_turtle]) --> B[rclpy.init y creación del nodo move_turtle]
    B --> C[Publicador /turtle1/cmd_vel, suscripción /turtle1/pose, clientes set_pen, teleport_absolute y clear]
    C --> D[Hilo lector de teclado en modo cbreak]
    D --> E{Temporizador de control 50 Hz}
    E --> F[Leer teclas de la cola]
    F --> G{¿Qué tecla?}
    G -- Flechas --> H[Control manual: pulso de v o ω de 0,25 s]
    G -- s / t --> I[Figura: pasos de velocidad en lazo abierto]
    G -- a --> J[Trayectoria automática con anticipación de bordes]
    G -- Shift + letra --> K[Letra: trazos con ir_a en lazo cerrado y lápiz]
    G -- r / p --> L[Servicios: teleport_absolute, clear, set_pen]
    G -- q --> M[Detener: vaciar la cola y publicar v = 0]
    G -- Ninguna --> N[Avanzar el paso actual de la cola]
    H --> O[Publicar Twist en /turtle1/cmd_vel]
    I --> N
    J --> N
    K --> N
    L --> N
    N --> P[Leer /turtle1/pose]
    P --> O
    M --> O
    O --> Q{¿Ctrl + C?}
    Q -- No --> E
    Q -- Sí --> R[Publicar v = 0, restaurar la terminal, destruir el nodo y rclpy.shutdown]
    R --> S([Fin])

    T([Inicio: turtle_follower]) --> U[Llamar /spawn para crear turtle2]
    U --> V{Temporizador 20 Hz}
    V --> W[Leer /turtle1/pose y /turtle2/pose]
    W --> X[Calcular distancia d y error de rumbo e_θ]
    X --> Y{¿d > d_min?}
    Y -- Sí --> Z["v = kv·(d − d_min)·cos e_θ, ω = kw·e_θ"]
    Y -- No --> ZZ[v = 0, ω = 0]
    Z --> AA[Publicar Twist en /turtle2/cmd_vel]
    ZZ --> AA
    AA --> AB{¿Ctrl + C?}
    AB -- No --> V
    AB -- Sí --> AC([Publicar v = 0 y cerrar])
    P -. pose de turtle1 .-> W
```

### 3. Resultados

#### 3.1 Funcionamiento

| Control manual | Figuras (`s` y `t`) |
|---|---|
| <img src="media/img/01_control_manual.png" width="330"> | <img src="media/img/02_figuras.png" width="330"> |
| **Iniciales (`Shift` + `DATS` y `JSZR`)** | **Automática (`a`) con turtle2 siguiendo (rastro rojo)** |
| <img src="media/img/03_iniciales.png" width="330"> | <img src="media/img/04_automatica_lider_seguidor.png" width="330"> |

<p align="center"><img src="media/img/06_lider_seguidor.gif" width="320"><br><em>Trayectoria automática de turtle1 (blanco) con turtle2 siguiéndola (rojo), 30 s.</em></p>

El registro completo de la sesión está en [`media/consola/move_turtle.log`](media/consola/move_turtle.log): muestra cada acción y su «Listo», y las letras puestas en cola.

#### 3.2 Verificación de la arquitectura ROS 2

Todas las salidas se tomaron con `turtlesim`, `turtle_follower` y `move_turtle` corriendo.

**`ros2 node list`** — lista los nodos vivos en el grafo. Aparecen los tres procesos del sistema: el simulador y los dos nodos propios. ([salida](media/consola/ros2_node_list.txt))

```text
/move_turtle
/turtle_follower
/turtlesim
```

**`ros2 topic list -t`** — lista los tópicos con su tipo. Cada tortuga que crea `turtlesim` tiene su propio espacio de nombres con `cmd_vel` (entrada de velocidad), `pose` (salida de posición) y `color_sensor`. Por eso `turtle2` aparece en cuanto el seguidor la crea con `/spawn`. ([salida](media/consola/ros2_topic_list.txt))

```text
/parameter_events [rcl_interfaces/msg/ParameterEvent]
/rosout [rcl_interfaces/msg/Log]
/turtle1/cmd_vel [geometry_msgs/msg/Twist]
/turtle1/color_sensor [turtlesim_msgs/msg/Color]
/turtle1/pose [turtlesim_msgs/msg/Pose]
/turtle2/cmd_vel [geometry_msgs/msg/Twist]
/turtle2/color_sensor [turtlesim_msgs/msg/Color]
/turtle2/pose [turtlesim_msgs/msg/Pose]
```

**`ros2 topic echo /turtle1/pose`** — muestra los mensajes que llegan al tópico. Es la realimentación que usan `move_turtle` (letras y trayectoria automática) y `turtle_follower`: posición (x, y) en metros, orientación θ en radianes y velocidades actuales. ([salida](media/consola/ros2_topic_echo_turtle1_pose.txt))

```text
x: 9.672611236572266
y: 4.0515546798706055
theta: 1.413629412651062
linear_velocity: 0.0
angular_velocity: 0.0
---
```

**`ros2 topic info /turtle1/cmd_vel -v`** — muestra quién publica y quién se suscribe a un tópico, y con qué QoS. Confirma que el único publicador de `/turtle1/cmd_vel` es `move_turtle`, sin `turtle_teleop_key`, y que el suscriptor es `turtlesim`. Los dos usan QoS confiable (RELIABLE) y volátil, así que son compatibles. ([salida completa](media/consola/ros2_topic_info_turtle1_cmd_vel.txt))

```text
Type: geometry_msgs/msg/Twist
Publisher count: 1
Node name: move_turtle
Endpoint type: PUBLISHER
Subscription count: 1
Node name: turtlesim
Endpoint type: SUBSCRIPTION
```

**`ros2 service list -t`** — lista los servicios con su tipo. Además de los de parámetros que crea cada nodo, están los de `turtlesim` que usa el laboratorio: `/spawn`, `/clear`, `/reset`, `/kill` y, por tortuga, `set_pen`, `teleport_absolute` y `teleport_relative`. Los servicios son petición-respuesta: el cliente espera una respuesta, a diferencia de un tópico. ([salida completa](media/consola/ros2_service_list.txt))

```text
/clear [std_srvs/srv/Empty]
/kill [turtlesim_msgs/srv/Kill]
/reset [std_srvs/srv/Empty]
/spawn [turtlesim_msgs/srv/Spawn]
/turtle1/set_pen [turtlesim_msgs/srv/SetPen]
/turtle1/teleport_absolute [turtlesim_msgs/srv/TeleportAbsolute]
/turtle1/teleport_relative [turtlesim_msgs/srv/TeleportRelative]
/turtle2/set_pen [turtlesim_msgs/srv/SetPen]
/turtle2/teleport_absolute [turtlesim_msgs/srv/TeleportAbsolute]
/turtle2/teleport_relative [turtlesim_msgs/srv/TeleportRelative]
...
```

**`rqt_graph`** — dibuja el grafo de nodos (óvalos) y tópicos (rectángulos), en modo *Nodes/Topics (all)*:
- `move_turtle` escribe en `/turtle1/cmd_vel` y lee `/turtle1/pose`.
- `turtle_follower` lee las dos poses y escribe en `/turtle2/cmd_vel`.
- `turtlesim` cierra el lazo: lee los `cmd_vel` y publica las `pose`.

Los servicios no aparecen en el grafo porque no son flujos continuos de datos. Las salidas de `ros2 node info` de cada nodo propio están en [`media/consola/`](media/consola/).

<p align="center"><img src="media/img/05_rqt_graph.png" width="700"></p>

### 4. Análisis

- **Lazo abierto vs. lazo cerrado.**
  - El cuadrado y el triángulo dependen solo de velocidades y tiempos. Por eso acumulan el error de temporización del temporizador de 50 Hz frente al ciclo de integración de turtlesim (~62,5 Hz). En las pruebas, el cuadrado cerró con un error de unos 2 cm y el triángulo de unos 10 cm, porque cada giro de más o de menos desvía los lados siguientes.
  - Las letras usan la pose como realimentación y por eso quedan con esquinas limpias y del tamaño exacto, aunque tarden más (unos 10 s por letra).
- **No bloquear el nodo.** Con `time.sleep` dentro de un callback, el executor no atiende las suscripciones: la pose quedaría congelada y el teclado sin respuesta. La cola de pasos evaluada en el temporizador mantiene el nodo reactivo, y por eso `q` detiene una figura a la mitad.
- **Separación en dos nodos.**
  - Teclado/figuras y seguimiento son responsabilidades independientes. El seguidor solo necesita las poses y puede correr, reiniciarse o cambiar de ganancias sin tocar `move_turtle`; es el patrón publicador-suscriptor que desacopla los procesos en ROS 2.
  - El *launch* agrupa lo que no necesita terminal (turtlesim + seguidor). `move_turtle` se corre aparte porque lee el teclado de su propia terminal.
- **Detalles propios de Lyrical:**
  - Los tipos de turtlesim están en `turtlesim_msgs`.
  - `RcutilsLogger` ya no tiene `warn()`, solo `warning()`.
  - Al llamar `set_pen` desde la terminal, la clave `off` debe ir entre comillas (`"off": 0`), porque YAML interpreta `off` como booleano y la llamada falla con *Failed to populate field*.

## 📷 Evidencias

- Capturas de funcionamiento: [`media/img/`](media/img/) (control manual, figuras, iniciales, automática con líder-seguidor, `rqt_graph` y GIF).
- Salidas de consola de los comandos de inspección y registros de los nodos: [`media/consola/`](media/consola/).
- Video explicativo (máximo 10 min, con la intro oficial de LabSIR, diapositiva de integrantes y aportes, desarrollo, arquitectura y conclusiones): **[pendiente: enlace de YouTube]**

## ✅ Conclusiones

- ROS 2 organiza una aplicación como un grafo de nodos independientes que se comunican por tópicos (flujos continuos, publicador-suscriptor) y servicios (petición-respuesta). En este laboratorio los tópicos llevaron velocidades y poses, y los servicios las acciones puntuales: crear tortugas, mover el lápiz, teletransportar y limpiar.
- Leer el teclado directamente desde el nodo, con un hilo en modo *cbreak* y una cola, reemplaza a `turtle_teleop_key` sin perder la respuesta inmediata, y permite combinar control manual con funciones automáticas en un mismo nodo.
- Ejecutar las figuras como una cola de pasos evaluada por un temporizador mantiene el nodo siempre reactivo: cualquier tecla interrumpe lo que esté en curso y las suscripciones siguen actualizándose.
- La realimentación de la pose marca la diferencia en precisión: las figuras en lazo abierto acumulan error de temporización, mientras que las letras y el seguidor, en lazo cerrado, llegan a donde deben.
- Las herramientas de inspección (`ros2 node`, `topic`, `service` y `rqt_graph`) permiten verificar la arquitectura real del sistema sin leer el código: quién publica, quién escucha y con qué tipos de mensaje.

## 📚 Referencias

1. LabSIR UN. *Intro Linux - Ubuntu 22.04*. GitHub. https://github.com/labsir-un/ROB_Intro_Linux
2. LabSIR UN. *Intro ROS 2 Lyrical Luth*. GitHub. https://github.com/labsir-un/Robotica_2026-II_Instalacion_ROS2_Lyrical_Ubuntu_26.04
3. LabSIR UN. *Intro Turtlesim con ROS 2 Lyrical Luth*. GitHub. https://github.com/labsir-un/Robotica_2026-II_Turtlesim_ROS2_Lyrical
4. LabSIR UN. *Arquitectura de funcionamiento de ROS 2 Lyrical Luth*. GitHub. https://github.com/labsir-un/Robotica_2026-II_Arquitectura_Funcionamiento_ROS2_Graph
5. Open Robotics. *ROS 2 Lyrical Luth Installation Guide*. https://docs.ros.org/en/lyrical/Get-Started/Installation.html
6. Open Robotics. *Using turtlesim, ros2, and rqt*. https://docs.ros.org/en/lyrical/Get-Started/Introducing-Turtlesim/Introducing-Turtlesim.html

</div>
