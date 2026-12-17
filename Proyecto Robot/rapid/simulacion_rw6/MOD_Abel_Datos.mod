MODULE MOD_Abel_Datos
    ! ======================================================================
    ! Proyecto Final Robotica 2026-II - LabSIR
    ! Estacion 4: Inspeccion y entrega de producto
    ! ABB IRB 140 "Abel" + Pincher X100 P4
    !
    ! Datos de la estacion: herramienta, sistemas de coordenadas, puntos,
    ! recetas, velocidades y tiempos.
    !
    ! IMPORTANTE: los valores marcados con [CALIBRAR] son de partida y deben
    ! tocarse en la celda real (TCP, work objects y alturas).
    ! ======================================================================

    ! ---- Definicion de receta ----
    RECORD receta
        string codigo;      ! "C0", "E1", "E2", "E3"
        num nComp;          ! componentes esperados en el producto
        num zAgarre;        ! altura de agarre sobre el fixture [mm]
        num rzAgarre;       ! giro de la pinza alrededor de Z [deg]
    ENDRECORD

    ! Indices de la tabla:
    !   1 = C0: accesorio suelto (codo, union, tee o tubo)
    !   2 = E1: tubo + union + tubo (lineal)
    !   3 = E2: tubo + codo + tubo (en L)
    !   4 = E3: hasta 3 tubos + tee (en T)
    CONST receta tblRecetas{4} :=
        [
        ["C0", 1, 12, 0],
        ["E1", 3, 12, 0],
        ["E2", 3, 12, 0],
        ["E3", 4, 12, 0]
        ];

    ! ---- Herramienta: pinza paralela con mordazas en V para PVC 1/2" ----
    ! [CALIBRAR] TCP con el metodo de 4 puntos; masa y CoG medidos.
    PERS tooldata tPinzaPVC := [TRUE,[[0,57.5,148.82],[0.965926,-0.258819,0,0]],[0.6,[0,15,75],[1,0,0,0],0,0,0]];  ! Gripper.sat, soporte 30 grados

    ! Carga de la pieza agarrada (subconjunto de PVC) [CALIBRAR]
    PERS loaddata loadPVC := [0.15,[0,0,20],[1,0,0,0],0,0,0];

    ! ---- Sistemas de coordenadas (work objects) ----
    ! Fixture de inspeccion donde E3 entrega y P4 posiciona la pieza.
    ! [CALIBRAR] metodo de 3 puntos sobre la base del fixture.
    TASK PERS wobjdata wobjFixture :=
        [FALSE,TRUE,"",[[300,380,0],[1,0,0,0]],[[0,0,0],[1,0,0,0]]];

    ! Banda transportadora de producto terminado (misma banda del Lab 1).
    ! Se parte del marco calibrado en el Lab 1 (wobjTortaA). En el Lab 1 el
    ! marco estaba sobre la tapa de la caja: [CALIBRAR] sobre la superficie
    ! de la banda o de la bandeja que se use.
    TASK PERS wobjdata wobjBanda :=
        [FALSE,TRUE,"",[[688.16,-44.98,162.20],[0.707106781,0,0,0.707106781]],[[0,0,0],[1,0,0,0]]];

    ! Bastidor de contenedores (rechazo, reproceso y categorias del modo C).
    ! [CALIBRAR] origen = esquina del contenedor 1.
    TASK PERS wobjdata wobjContenedores :=
        [FALSE,TRUE,"",[[0,-380,0],[1,0,0,0]],[[0,0,0],[1,0,0,0]]];

    ! ---- Puntos base (pinza apuntando hacia abajo) ----
    CONST robtarget pFixture :=
        [[0,0,0],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    ! Mismo punto de dejada que el centro del dibujo del Lab 1 (pPlano)
    CONST robtarget pBandaDejar :=
        [[137.5,100,0],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget pSlotBase :=
        [[0,0,0],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];

    ! ---- Contenedores: desplazamiento [x,y] de cada uno en wobjContenedores ----
    ! 1=CODO  2=UNION  3=TEE  4=TUBO  5=RECHAZO  6=REPROCESO
    CONST num tblSlots{6,2} :=
        [
        [0,0], [160,0], [320,0],
        [0,-150], [160,-150], [320,-150]
        ];
    CONST num SLOT_RECHAZO := 5;
    CONST num SLOT_REPROCESO := 6;
    CONST num nCapacidadSlot := 10;     ! piezas maximas por contenedor
    CONST string sSlots{6} := ["CODO","UNION","TEE","TUBO","RECHAZO","REPROCESO"];

    ! ---- Posiciones articulares ----
    ! HOME: fuera de la banda (x < 450 mm) y por encima de fixture/contenedores
    CONST jointtarget jHomeAbel :=
        [[0,-30,30,0,90,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    ! Postura intermedia girada hacia los contenedores (lado -Y). Se pasa por aqui
    ! antes de bajar al contenedor para que MoveJ (ConfJ \Off) use la configuracion
    ! normal (codo arriba) y no se eche hacia atras por encima del robot.
    CONST jointtarget jSobreContenedores :=
        [[-70,-30,30,0,90,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    ! Mantenimiento (heredada del Lab 1)
    CONST jointtarget jManttoAbel :=
        [[0,-25,-15,0,45,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];

    ! ---- Velocidades ----
    CONST speeddata vRapido := v500;    ! traslados en aire
    CONST speeddata vAprox := v200;     ! aproximaciones
    CONST speeddata vFino := v50;       ! ultimo tramo de agarre / dejada

    ! ---- Alturas [mm] ----
    CONST num zAprox := 100;            ! aproximacion vertical sobre cada punto
    CONST num zSoltar := 40;            ! altura de suelta sobre el fondo del contenedor
    CONST num zSubirHome := 120;        ! subida antes de ir a HOME

    ! ---- Tiempos [s] ----
    CONST num tPinza := 0.5;            ! cierre / apertura de la pinza
    PERS num tMaxTransfer := 60;        ! espera maxima de la transferencia E3 -> E4
    PERS num tMaxP4 := 30;              ! espera maxima del Pincher P4
    PERS num tMaxVision := 10;          ! espera maxima del resultado de vision

    ! ---- Banda (heredado del Lab 1, ajustar experimentalmente) ----
    PERS num TiempoSalidaBanda := 5;    ! tiempo para evacuar el producto [s]
    CONST num TiempoMuertoBanda := 0.3; ! pausa al cambiar de sentido [s]
    CONST num TiempoFrenoBanda := 0.8;  ! espera de parada mecanica [s]

ENDMODULE
