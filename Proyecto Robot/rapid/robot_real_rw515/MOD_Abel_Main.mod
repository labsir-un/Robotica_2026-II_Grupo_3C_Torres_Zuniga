MODULE MOD_Abel_Main
    ! UN SOLO MODULO (requisito del robot Abel): datos + E/S + programa.
    ! Partes: 1) DATOS  2) SENALES Y BANDERAS  3) ESTADOS Y CONTADORES  4) RUTINAS DE E/S  5) PROGRAMA

    ! ######################################################################
    ! 1) DATOS: herramienta, work objects, puntos, recetas, tiempos
    ! ######################################################################
    ! ======================================================================
    ! Proyecto Final Robotica 2026-II - LabSIR
    ! Estacion 4: Inspeccion y entrega de producto
    ! ABB IRB 140 "Abel" (solo la parte del ABB, sin Pincher P4)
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
    ! Fixture donde E3 entrega la pieza.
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

    ! ---- Contenedores: 3 cajas, una por resultado de inspeccion ----
    ! Desplazamiento [x,y] de cada caja en wobjContenedores (modelo contenedores_3.stl)
    ! 1=APROBADO  2=RECHAZADO  3=REPROCESO
    CONST num tblSlots{3,2} := [[0,0], [160,0], [320,0]];
    CONST num SLOT_APROBADO := 1;
    CONST num SLOT_RECHAZO := 2;
    CONST num SLOT_REPROCESO := 3;
    CONST num nCapacidadSlot := 10;     ! piezas maximas por contenedor
    CONST string sSlots{3} := ["APROBADO","RECHAZADO","REPROCESO"];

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
    PERS num tMaxVision := 10;          ! espera maxima del resultado de vision

    ! ---- Agarre en la banda y cajas: grabados en Abel (16/12/2026) ----
    ! Todos en wobjBanda con la herramienta tPinzaPVC (como se grabaron en el FlexPendant).
    ! nuevoAgarre: punto donde la pinza toma la pieza en la banda.
    PERS robtarget pAgarreBanda :=
        [[-436.9,130.61,-34.32],[0.10835,-0.04257,-0.978,-0.17308],[-1,0,-1,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    ! Cajas (punto de suelta de la pieza): 1=APROBADO 2=RECHAZADO 3=REPROCESO [CONFIRMAR orden]
    PERS robtarget pCaja1 :=
        [[-635.4,1029.7,-149.8],[0.10835,-0.04257,-0.978,-0.17308],[-2,0,-1,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    PERS robtarget pCaja2 :=
        [[-635.5,731.1,-149.8],[0.10835,-0.04257,-0.978,-0.17308],[-1,0,-1,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    PERS robtarget pCaja3 :=
        [[-635.6,526.0,-150.0],[0.10835,-0.04257,-0.978,-0.17308],[-1,0,-1,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    ! TRUE si se grabaron con tool0 (sin la pinza como herramienta activa)
    PERS bool bAgarreConTool0 := FALSE;
    ! Herramienta con la que se mueve en el agarre (se copia de tool0 o tPinzaPVC).
    ! Los movimientos exigen una tooldata PERS, por eso no es una VAR local.
    PERS tooldata tAgarreUso := [TRUE,[[0,57.5,148.82],[0.965926,-0.258819,0,0]],[0.6,[0,15,75],[1,0,0,0],0,0,0]];
    ! Postura alta sobre la banda antes de bajar a agarrar [CALIBRAR]
    PERS jointtarget jSobreBanda :=
        [[160,-20,20,0,90,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    ! Tiempo que avanza la banda para llevar la pieza desde el extremo del motor
    ! hasta el punto de agarre (0 = la pieza ya queda en el punto de agarre) [AJUSTAR]
    PERS num tTransporte := 0;
    ! Espera entre consultas a la vision cuando no hay pieza en la banda [s]
    PERS num tReintentoVision := 1;

    ! ---- Banda (heredado del Lab 1, ajustar experimentalmente) ----
    PERS num TiempoSalidaBanda := 5;    ! tiempo para evacuar el producto [s]
    CONST num TiempoMuertoBanda := 0.3; ! pausa al cambiar de sentido [s]
    CONST num TiempoFrenoBanda := 0.8;  ! espera de parada mecanica [s]

    ! ######################################################################
    ! 2) SENALES DE E/S Y BANDERAS
    ! ######################################################################
    ! ======================================================================
    ! Estacion 4 - ABB IRB 140 "Abel"
    ! Senales de E/S, protocolo de transferencia,
    ! vision y control de la banda transportadora (logica del Lab 1).
    !
    ! El programa usa nombres logicos (alias). La tabla de ConfigurarIO
    ! los asocia a las senales del IRC5.
    !
    ! VERSION ROBOTWARE 5.15 (IRC5_ABEL): DI_01..DI_06 y DO_01..DO_06 son
    ! FISICAS (tarjeta DSQC_652) y NO se usan. La HMI, E3 y vision usan
    ! senales VIRTUALES propias (HMI_*, E3_*, E4_*, VIS_*, CLS_*; Access All,
    ! ver EIO_Abel_RW5_*.cfg). Fisicas usadas: FWD_Conveyor, BWD_Conveyor y
    ! la pinza (sSenalPinza, por defecto la virtual HMI_PINZA).
    ! ======================================================================

    ! Salida que mueve la electrovalvula de la pinza: DO_04 (1 = cerrar).
    ! Si resulta ser otra (DO_05/DO_06), cambiar solo este texto.
    ! "HMI_PINZA" = virtual, para probar sin mover la pinza real.
    PERS string sSenalPinza := "DO_04";   ! electrovalvula de la pinza (tarjeta DSQC_652)

    ! ---- Entradas (HMI / supervisor) ----
    VAR signaldi diStart;           ! orden START
    VAR signaldi diStop;            ! orden STOP (parada controlada)
    VAR signaldi diReset;           ! orden RESET tras una falla
    VAR signaldi diHome;            ! orden HOME
    VAR signaldi diRecB0;           ! receta bit 0  (00=C0 01=E1 10=E2 11=E3)
    VAR signaldi diRecB1;           ! receta bit 1
    ! ---- Entradas (estacion 3 y fixture) ----
    VAR signaldi diE3Solicita;      ! E3 solicita entregar / mantiene ocupada la zona
    VAR signaldi diPzaFixture;      ! sensor de pieza presente en el fixture
    ! ---- Entradas (vision) ----
    VAR signaldi diVisionOK;        ! resultado de vision disponible
    VAR signaldi diVisB0;           ! resultado bit 0 (01=APROBADO 10=RECHAZADO 11=REPROCESO)
    VAR signaldi diVisB1;           ! resultado bit 1
    VAR signaldi diClsB0;           ! clase bit 0 (00=CODO 01=UNION 10=TEE 11=TUBO)
    VAR signaldi diClsB1;           ! clase bit 1

    ! ---- Salidas ----
    VAR signaldo doEst0;            ! estado bit 0  (codigo 0..5 hacia la HMI)
    VAR signaldo doEst1;            ! estado bit 1
    VAR signaldo doEst2;            ! estado bit 2
    VAR signaldo doE4Libre;         ! E4 libre: autoriza la transferencia desde E3
    VAR signaldo doE4Acuse;         ! acuse de pieza presente hacia E3
    VAR signaldo doSolicVision;     ! disparo de captura de inspeccion
    VAR signaldo doPinza;           ! 1 = cerrar pinza, 0 = abrir (sSenalPinza)
    VAR signaldo doPinzaHMI;        ! copia del estado de la pinza para la HMI (HMI_PINZA)
    VAR signaldo doCicloOK;         ! pulso de ciclo terminado (contador HMI)
    VAR signaldo doFalla;           ! estacion en FAULT
    VAR signaldo doBandaAvance;     ! banda hacia adelante (FWD_Conveyor del Lab 1)
    VAR signaldo doBandaRetro;      ! banda hacia atras (BWD_Conveyor del Lab 1)

    ! ---- Banderas ----
    PERS bool bAbelEnBanda := FALSE;    ! TRUE cuando Abel ocupa la zona de la banda
    PERS bool bAbelEnFixture := FALSE;  ! TRUE cuando Abel ocupa la zona del fixture


    ! ######################################################################
    ! 3) ESTADOS, CONFIGURACION Y CONTADORES
    ! ######################################################################
    ! ======================================================================
    ! Proyecto Final Robotica 2026-II - LabSIR
    ! Estacion 4: Inspeccion y entrega de producto
    ! ABB IRB 140 "Abel" (solo la parte del ABB, sin Pincher P4)
    !
    ! Secuencia (guia, seccion 5.4):
    !   1. Recibir el producto de E3 (protocolo de transferencia)
    !   2. Vision: APROBADO / RECHAZADO / REPROCESO
    !   3. Abel deposita la pieza en su caja
    !   4. Actualizar conteos, registro y autorizar el siguiente ciclo
    !
    ! VERSION ROBOTWARE 5.15: la HMI es la app ScreenMaker "HMI_Abel" del
    ! FlexPendant (no hay IoT Gateway/Node-RED en RW5).
    ! Ordenes de la HMI por entradas virtuales: HMI_START, HMI_STOP,
    ! HMI_RESET, HMI_HOME, HMI_REC0/HMI_REC1 receta (ver MOD_Abel_IO).
    ! Dejar bSimVision = TRUE: la camara dependia de Node-RED.
    ! bSimulacion = TRUE: E3 y vision se simulan solos (confirmacion
    ! automatica y resultados de tblSimResultado en rotacion), para probar
    ! en RobotStudio sin el resto de la linea.
    ! bSimVision = TRUE: resultado de vision simulado (tabla). FALSE: camara
    ! USB real via Node-RED (Vision\inspeccion.py). Es independiente de
    ! bSimulacion: se puede usar la camara con E3 aun simulada.
    ! ======================================================================

    ! ---- Estados funcionales comunes (guia, seccion 6.1) ----
    CONST num EST_IDLE := 0;
    CONST num EST_READY := 1;
    CONST num EST_RUN := 2;
    CONST num EST_WAIT := 3;
    CONST num EST_FAULT := 4;
    CONST num EST_DONE := 5;
    CONST string sEstados{6} := ["IDLE","READY","RUN","WAIT","FAULT","DONE"];

    ! ---- Resultados de inspeccion ----
    CONST num RES_NINGUNO := 0;
    CONST num RES_APROBADO := 1;
    CONST num RES_RECHAZADO := 2;
    CONST num RES_REPROCESO := 3;
    CONST string sResultados{3} := ["APROBADO","RECHAZADO","REPROCESO"];

    ! ---- Pieza que reporta la vision (codigo de 4 bits VIS_B0,VIS_B1,CLS_B0,CLS_B1) ----
    ! Mismo codigo que Vision\detectar_banda.py
    CONST num PZ_NADA := 0;
    CONST num PZ_VARIAS := 11;
    CONST string sPiezas{12} := ["NADA","UNION","CODO","TEE","TUBO","E1","E2","E3","E1_INC","E2_INC","E3_INC","VARIAS"];
    ! Simulacion de vision: piezas que van saliendo en rotacion
    CONST num tblSimPieza{8} := [1, 5, 8, 11, 2, 6, 9, 7];

    ! ---- Codigos de falla ----
    CONST num FALLA_PARO := 1;              ! STOP / perdida de autorizacion
    CONST num FALLA_TRANSFER := 2;          ! bloqueo de transferencia E3 -> E4
    CONST num FALLA_FIXTURE_OCUPADO := 3;   ! fixture ocupado
    CONST num FALLA_ZONA := 4;              ! violacion de zona compartida
    CONST num FALLA_VISION := 6;            ! imagen no valida / sin respuesta
    CONST num FALLA_PICK := 7;              ! pick fallido
    CONST num FALLA_SALIDA := 8;            ! contenedor lleno / salida ocupada
    CONST num FALLA_BANDA := 9;             ! falla de la banda

    ! ---- Configuracion ----
    PERS bool bSimulacion := TRUE;      ! FALSE en la celda real
    PERS bool bSimVision := TRUE;       ! FALSE = camara real (Node-RED + inspeccion.py)
    PERS num nReceta := 1;              ! indice en tblRecetas (1=C0 .. 4=E3)

    ! ---- Simulacion: resultados de vision que se van alternando ----
    ! [resultado, clase]: resultado 1=APROBADO 2=RECHAZADO 3=REPROCESO,
    ! clase 1=CODO 2=UNION 3=TEE 4=TUBO (la clase solo se usa en C0)
    CONST num tblSimResultado{6,2} :=
        [[1,1], [2,1], [1,3], [3,1], [1,2], [1,4]];

    ! ---- Estado y registro ----
    PERS num nEstado := 0;
    PERS num nFalla := 0;
    PERS string sFalla := "";
    PERS num tCicloUltimo := 0;
    VAR clock clkCiclo;
    VAR num nResultado := 0;
    VAR num nClase := 1;                ! 1=CODO 2=UNION 3=TEE 4=TUBO
    VAR intnum intStop;                 ! interrupcion de STOP (HMI_STOP) desde la HMI

    ! ---- Contadores (indicadores de la guia, seccion 11) ----
    PERS num cntInspeccionadas := 0;
    PERS num cntAprobadas := 0;
    PERS num cntRechazadas := 0;
    PERS num cntReproceso := 0;
    PERS num cntFallas := 0;
    PERS num cntSlot{3} := [0,0,0];      ! piezas en cada caja (APROBADO, RECHAZADO, REPROCESO)
    PERS bool bAprobadoABanda := FALSE;  ! TRUE = en recetas E1..E3 lo aprobado va a la banda


    ! ######################################################################
    ! 4) RUTINAS DE E/S: ConfigurarIO, transferencia E3, vision, pinza, banda
    ! ######################################################################
    ! ==== Tabla de asignacion: senal fisica -> nombre logico ====
    PROC ConfigurarIO()
        ! AliasIO necesita el nombre en una variable (parametro REF)
        VAR string s;

        s := "HMI_START"; AliasIO s, diStart;
        s := "HMI_STOP"; AliasIO s, diStop;
        s := "HMI_RESET"; AliasIO s, diReset;
        s := "HMI_HOME"; AliasIO s, diHome;
        s := "HMI_REC0"; AliasIO s, diRecB0;
        s := "HMI_REC1"; AliasIO s, diRecB1;
        s := "E3_SOLICITA"; AliasIO s, diE3Solicita;
        s := "PZA_FIXTURE"; AliasIO s, diPzaFixture;
        s := "VIS_OK"; AliasIO s, diVisionOK;
        s := "VIS_B0"; AliasIO s, diVisB0;
        s := "VIS_B1"; AliasIO s, diVisB1;
        s := "CLS_B0"; AliasIO s, diClsB0;
        s := "CLS_B1"; AliasIO s, diClsB1;

        s := "HMI_EST0"; AliasIO s, doEst0;
        s := "HMI_EST1"; AliasIO s, doEst1;
        s := "HMI_EST2"; AliasIO s, doEst2;
        s := "E4_LIBRE"; AliasIO s, doE4Libre;
        s := "E4_ACUSE"; AliasIO s, doE4Acuse;
        s := "VIS_SOLICITA"; AliasIO s, doSolicVision;
        s := sSenalPinza; AliasIO s, doPinza;   ! AliasIO no acepta un PERS directo
        s := "HMI_PINZA"; AliasIO s, doPinzaHMI;
        s := "HMI_CICLO"; AliasIO s, doCicloOK;
        s := "HMI_FALLA"; AliasIO s, doFalla;
        s := "FWD_Conveyor"; AliasIO s, doBandaAvance;
        s := "BWD_Conveyor"; AliasIO s, doBandaRetro;
    ENDPROC

    ! ==== Espera de una senal externa con tiempo maximo ====
    ! En simulacion la otra estacion "responde" sola despues de 0,5 s.
    ! Tambien aborta si llega STOP.
    PROC EsperarExterna(VAR signaldi sig, num valor, string texto, num tMax, num codFalla)
        VAR bool bTO;

        IF bSimulacion THEN
            TPWrite "SIM: " + texto;
            WaitTime 0.5;
            IF DInput(diStop) = 1 Falla FALLA_PARO, "STOP durante: " + texto;
            RETURN;
        ENDIF

        TPWrite "Esperando: " + texto;
        IF tMax > 0 THEN
            WaitUntil (DInput(sig) = valor) OR (DInput(diStop) = 1) \MaxTime:=tMax \TimeFlag:=bTO;
            IF bTO Falla codFalla, "Tiempo agotado: " + texto;
        ELSE
            WaitUntil (DInput(sig) = valor) OR (DInput(diStop) = 1);
        ENDIF
        IF DInput(diStop) = 1 Falla FALLA_PARO, "STOP durante: " + texto;
    ENDPROC

    ! ==== Esperar una pieza en la banda ====
    ! La pieza llega por el extremo del motor (antes la dejaba el Pincher).
    ! Si tTransporte > 0 la banda la acerca al punto de agarre. Luego se consulta
    ! a la vision hasta que vea una pieza (PZ_NADA = banda vacia).
    FUNC num EsperarPiezaEnBanda()
        VAR num pieza;

        TPWrite "Esperando pieza en la banda";
        IF tTransporte > 0 THEN
            BandaAvanzar;
            WaitTime tTransporte;
            BandaParar;
        ENDIF
        pieza := SolicitarInspeccion();
        WHILE pieza = PZ_NADA DO
            IF DInput(diStop) = 1 Falla FALLA_PARO, "STOP esperando pieza";
            WaitTime tReintentoVision;
            pieza := SolicitarInspeccion();
        ENDWHILE
        RETURN pieza;
    ENDFUNC

    ! ==== Inspeccion por vision: devuelve el codigo de la pieza (0..11) ====
    FUNC num SolicitarInspeccion()
        VAR num pieza;
        VAR num k;
        VAR bool bTO;

        TPWrite "Solicitando inspeccion por vision";
        IF bSimVision THEN
            ! Piezas en rotacion para recorrer todas las cajas
            k := (cntInspeccionadas MOD Dim(tblSimPieza, 1)) + 1;
            WaitTime 0.5;
            RETURN tblSimPieza{k};
        ENDIF

        ! Handshake con el PC de vision: VIS_SOLICITA en 1 hasta que llega VIS_OK
        IF DInput(diVisionOK) = 1 THEN
            WaitDI diVisionOK, 0 \MaxTime:=3 \TimeFlag:=bTO;
            IF bTO Falla FALLA_VISION, "VIS_OK sigue en 1 (vision sin reiniciar)";
        ENDIF
        Set doSolicVision;
        WaitDI diVisionOK, 1 \MaxTime:=tMaxVision \TimeFlag:=bTO;
        Reset doSolicVision;
        IF bTO Falla FALLA_VISION, "Vision sin respuesta";

        pieza := DInput(diVisB0) + 2 * DInput(diVisB1) + 4 * DInput(diClsB0) + 8 * DInput(diClsB1);
        IF pieza > PZ_VARIAS Falla FALLA_VISION, "Codigo de vision no valido";
        RETURN pieza;
    ENDFUNC

    ! ==== Abel decide la caja segun la receta elegida en la HMI ====
    !   C0     : accesorio o tubo suelto (UNION, CODO, TEE, TUBO) -> APROBADO
    !   E1..E3 : su ensamble completo -> APROBADO; su ensamble incompleto -> REPROCESO
    !   resto (otra pieza, VARIAS) -> RECHAZADO
    FUNC num DecidirCaja(num pieza)
        VAR string rec;

        rec := tblRecetas{nReceta}.codigo;
        IF rec = "C0" THEN
            IF pieza >= 1 AND pieza <= 4 RETURN RES_APROBADO;
        ELSEIF rec = "E1" THEN
            IF pieza = 5 RETURN RES_APROBADO;
            IF pieza = 8 RETURN RES_REPROCESO;
        ELSEIF rec = "E2" THEN
            IF pieza = 6 RETURN RES_APROBADO;
            IF pieza = 9 RETURN RES_REPROCESO;
        ELSEIF rec = "E3" THEN
            IF pieza = 7 RETURN RES_APROBADO;
            IF pieza = 10 RETURN RES_REPROCESO;
        ENDIF
        RETURN RES_RECHAZADO;
    ENDFUNC

    ! ==== Pinza ====
    PROC CerrarPinza()
        Set doPinza;
        Set doPinzaHMI;
        WaitTime tPinza;
        GripLoad loadPVC;
    ENDPROC

    PROC AbrirPinza()
        Reset doPinza;
        Reset doPinzaHMI;
        WaitTime tPinza;
        GripLoad load0;
    ENDPROC

    ! ======================================================================
    ! BANDA TRANSPORTADORA (misma logica de seguridad del Lab 1)
    ! ======================================================================
    PROC VerificarBandaLibre()
        IF bAbelEnBanda THEN
            BandaParar;
            TPWrite "ERROR: Abel dentro de la zona de la banda.";
            Falla FALLA_ZONA, "Movimiento de banda cancelado";
        ENDIF
    ENDPROC

    PROC BandaAvanzar()
        VerificarBandaLibre;
        Reset doBandaRetro;
        WaitTime TiempoMuertoBanda;
        IF DOutput(doBandaRetro) <> 0 THEN
            Falla FALLA_BANDA, "BWD_Conveyor sigue activa";
        ENDIF
        Set doBandaAvance;
        TPWrite "Banda: AVANCE";
    ENDPROC

    PROC BandaParar()
        Reset doBandaAvance;
        Reset doBandaRetro;
        WaitTime TiempoFrenoBanda;
    ENDPROC

    FUNC bool BandaDetenida()
        RETURN DOutput(doBandaAvance) = 0 AND DOutput(doBandaRetro) = 0;
    ENDFUNC

    PROC EvacuarProducto()
        TPWrite "Evacuando producto terminado";
        BandaAvanzar;
        WaitTime TiempoSalidaBanda;
        BandaParar;
        TPWrite "Banda: DETENIDA";
    ENDPROC

    ! ######################################################################
    ! 5) PROGRAMA PRINCIPAL Y CICLO
    ! ######################################################################
    ! ==== Programa principal ====
    PROC main()
        VAR bool bSeguir;

        InicializarEstacion;
        EsperarOrdenInicio;
        LeerReceta;
        IrAHomeAbel;

        bSeguir := TRUE;
        WHILE bSeguir DO
            SetEstado EST_READY;
            CicloEstacion4;
            bSeguir := OtroCiclo();
        ENDWHILE

        TPWrite "Estacion 4 detenida por STOP";
        SetEstado EST_IDLE;
    ENDPROC

    ! ==== Un ciclo completo de la estacion 4: banda -> vision -> caja ====
    PROC CicloEstacion4()
        VAR num pieza;

        ! 1. Esperar la pieza en la banda (la vision la detecta)
        SetEstado EST_WAIT;
        pieza := EsperarPiezaEnBanda();
        ClkReset clkCiclo;
        ClkStart clkCiclo;
        SetEstado EST_RUN;

        ! 2. Abel decide la caja segun la receta
        nResultado := DecidirCaja(pieza);
        TPWrite "Pieza " + sPiezas{pieza + 1} + " -> " + sResultados{nResultado};

        ! 3. Tomar la pieza de la banda y dejarla en su caja
        TomarDeBanda;
        DepositarSegunResultado nResultado;

        ! 4. Conteos, registro y siguiente ciclo
        ClkStop clkCiclo;
        tCicloUltimo := ClkRead(clkCiclo);
        ActualizarConteos nResultado;
        RegistrarCiclo nResultado;
        SetEstado EST_DONE;
        PulseDO \PLength:=0.5, doCicloOK;
        TPWrite "Ciclo terminado en " + NumToStr(tCicloUltimo,1) + " s";
    ENDPROC

    ! ==== Inicializacion ====
    PROC InicializarEstacion()
        TPErase;
        TPWrite "ESTACION 4 - ABB IRB 140 ABEL";
        TPWrite "Inspeccion y entrega de producto";
        ConfigurarIO;
        ! STOP de la HMI: parada inmediata (antes solo se revisaba al final del ciclo)
        IDelete intStop;
        CONNECT intStop WITH TrapStop;
        ISignalDI diStop, 1, intStop;
        ConfJ \Off;
        ConfL \Off;

        ! Salidas en estado seguro (la pinza no se abre sin confirmar)
        BandaParar;
        Reset doE4Libre;
        Reset doE4Acuse;
        Reset doSolicVision;
        Reset doFalla;

        IF DOutput(doPinza) = 1 THEN
            TPWrite "La pinza esta cerrada: retire la pieza y active RESET";
            WaitDI diReset, 1;
            WaitDI diReset, 0;
            AbrirPinza;
        ENDIF

        IF bSimulacion THEN
            TPWrite "*** MODO SIMULACION: E3 y vision simulados ***";
        ENDIF
        SetEstado EST_IDLE;
    ENDPROC

    ! ==== IDLE: esperar START (HOME se atiende mientras tanto) ====
    PROC EsperarOrdenInicio()
        VAR bool bStart;

        SetEstado EST_IDLE;
        TPWrite "IDLE: esperando START o HOME desde la HMI";
        bStart := FALSE;
        WHILE NOT bStart DO
            WaitUntil DInput(diStart) = 1 OR DInput(diHome) = 1;
            IF DInput(diStart) = 1 THEN
                bStart := TRUE;
            ELSE
                IrAHomeAbel;
                WaitDI diHome, 0;
            ENDIF
        ENDWHILE
        TPWrite "START recibido";
    ENDPROC

    ! ==== Seleccion de receta (HMI por 2 bits: HMI_REC0, HMI_REC1) ====
    PROC LeerReceta()
        nReceta := DInput(diRecB0) + 2 * DInput(diRecB1) + 1;
        IF tblRecetas{nReceta}.codigo = "C0" THEN
            TPWrite "Receta C0 - Modo C (clasificacion)";
        ELSE
            TPWrite "Receta " + tblRecetas{nReceta}.codigo + " - Modo E (ensamble)";
        ENDIF
    ENDPROC

    ! ==== Continuar o detenerse al final de cada ciclo ====
    ! Ciclos continuos mientras no llegue STOP (HMI_STOP)
    FUNC bool OtroCiclo()
        RETURN DInput(diStop) = 0;
    ENDFUNC

    ! ==== Tomar la pieza de la banda en pAgarreBanda (nuevoAgarre) ====
    PROC TomarDeBanda()
        IF bAgarreConTool0 THEN
            tAgarreUso := tool0;
        ELSE
            tAgarreUso := tPinzaPVC;
        ENDIF
        ! La banda quieta antes de entrar a su zona
        IF NOT BandaDetenida() BandaParar;
        AbrirPinza;
        bAbelEnBanda := TRUE;
        MoveJ Offs(pAgarreBanda, 0, 0, zAprox), vRapido, z20, tAgarreUso \WObj:=wobjBanda;
        MoveL pAgarreBanda, vFino, fine, tAgarreUso \WObj:=wobjBanda;
        CerrarPinza;
        MoveL Offs(pAgarreBanda, 0, 0, zAprox), vAprox, z10, tAgarreUso \WObj:=wobjBanda;
        bAbelEnBanda := FALSE;
    ENDPROC

    ! ==== Destino segun el resultado ====
    PROC DepositarSegunResultado(num res)
        TEST res
        CASE RES_APROBADO:
            ! 3 cajas: lo aprobado va a la caja APROBADO (opcional: banda en modo E)
            IF bAprobadoABanda AND tblRecetas{nReceta}.codigo <> "C0" THEN
                DejarEnBanda;
            ELSE
                DejarEnSlot SLOT_APROBADO;
            ENDIF
        CASE RES_RECHAZADO:
            DejarEnSlot SLOT_RECHAZO;
        CASE RES_REPROCESO:
            DejarEnSlot SLOT_REPROCESO;
        DEFAULT:
            Falla FALLA_VISION, "Resultado desconocido";
        ENDTEST
    ENDPROC

    PROC DejarEnSlot(num k)
        VAR robtarget pSlot;

        IF cntSlot{k} >= nCapacidadSlot THEN
            Falla FALLA_SALIDA, "Contenedor lleno: " + sSlots{k};
        ENDIF

        TPWrite "Depositando en caja " + sSlots{k};
        ! Puntos grabados en Abel (wobjBanda, tPinzaPVC)
        TEST k
        CASE 1:
            pSlot := pCaja1;
        CASE 2:
            pSlot := pCaja2;
        DEFAULT:
            pSlot := pCaja3;
        ENDTEST
        MoveJ Offs(pSlot, 0, 0, zAprox), vRapido, z20, tAgarreUso \WObj:=wobjBanda;
        MoveL pSlot, vAprox, fine, tAgarreUso \WObj:=wobjBanda;
        AbrirPinza;
        MoveL Offs(pSlot, 0, 0, zAprox), vAprox, z10, tAgarreUso \WObj:=wobjBanda;
        Incr cntSlot{k};
        MoveAbsJ jHomeAbel, vRapido, fine, tPinzaPVC;
    ENDPROC

    PROC DejarEnBanda()
        ! La banda debe estar detenida antes de que Abel entre a su zona
        IF NOT BandaDetenida() THEN
            BandaParar;
        ENDIF

        TPWrite "Depositando en banda de producto terminado";
        bAbelEnBanda := TRUE;
        MoveJ Offs(pBandaDejar, 0, 0, zAprox), vRapido, z20, tPinzaPVC \WObj:=wobjBanda;
        MoveL Offs(pBandaDejar, 0, 0, zSoltar), vAprox, fine, tPinzaPVC \WObj:=wobjBanda;
        AbrirPinza;
        MoveL Offs(pBandaDejar, 0, 0, zAprox), vAprox, z10, tPinzaPVC \WObj:=wobjBanda;
        MoveAbsJ jHomeAbel, vRapido, fine, tPinzaPVC;

        ! Abel en HOME: ya puede moverse la banda
        bAbelEnBanda := FALSE;
        EvacuarProducto;
    ENDPROC

    ! ==== Subir y volver a HOME (igual que en el Lab 1) ====
    PROC IrAHomeAbel()
        VAR robtarget pActual;
        VAR jointtarget jActual;
        VAR jointtarget jSubida;
        VAR bool bSubir := TRUE;

        pActual := CRobT(\Tool:=tPinzaPVC \WObj:=wobj0);
        pActual.trans.z := pActual.trans.z + zSubirHome;
        ! Si el punto de subida queda fuera de alcance (robot ya muy alto o
        ! estirado), el manejador de errores pone bSubir en FALSE y se va directo a HOME.
        jSubida := CalcJointT(pActual, tPinzaPVC \WObj:=wobj0);
        jActual := CJointT();
        IF NOT bSubir THEN
            TPWrite "HOME: subida fuera de alcance, voy directo a HOME";
        ELSEIF Abs(jActual.robax.rax_5) < 5 THEN
            ! Muneca en singularidad (eje 5 ~ 0, p. ej. tras un I-start): un MoveL
            ! da error 50026. MoveJ sube al mismo punto por ejes, sin girar la muneca
            ! (ConfJ \Off toma la configuracion mas cercana a la actual).
            MoveJ pActual, vAprox, z10, tPinzaPVC \WObj:=wobj0;
        ELSE
            MoveL pActual, vAprox, z10, tPinzaPVC \WObj:=wobj0;
        ENDIF
        MoveAbsJ jHomeAbel, vAprox, fine, tPinzaPVC;
        bAbelEnFixture := FALSE;
        bAbelEnBanda := FALSE;
    ERROR
        ! RobotWare 5.15 no tiene ERR_OUTSIDE_REACH: CalcJointT fuera de alcance da ERR_ROBLIMIT
        IF ERRNO = ERR_ROBLIMIT THEN
            bSubir := FALSE;
            TRYNEXT;
        ENDIF
    ENDPROC

    ! ==== Estado hacia la HMI (3 bits) ====
    PROC SetEstado(num e)
        nEstado := e;
        SetDO doEst0, e MOD 2;
        SetDO doEst1, (e DIV 2) MOD 2;
        SetDO doEst2, (e DIV 4) MOD 2;
        TPWrite "Estado E4: " + sEstados{e + 1};
    ENDPROC

    ! ==== STOP desde la HMI: frena el robot sobre su trayectoria y pasa a FAULT ====
    TRAP TrapStop
        IF nEstado = EST_IDLE OR nEstado = EST_FAULT RETURN;
        StopMove;
        ClearPath;
        StartMove;
        Falla FALLA_PARO, "STOP desde la HMI";
    ENDTRAP

    ! ==== Falla: parada segura, espera RESET y reinicia desde main ====
    PROC Falla(num codigo, string texto)
        BandaParar;
        Reset doE4Libre;
        Reset doE4Acuse;
        Reset doSolicVision;
        nFalla := codigo;
        sFalla := texto;
        Incr cntFallas;
        SetEstado EST_FAULT;
        Set doFalla;
        TPWrite "FALLA " + NumToStr(codigo, 0) + ": " + texto;
        RegistrarFalla codigo, texto;

        ! Reinicio solo despues de restablecer la condicion segura
        TPWrite "Corrija la causa y active RESET en la HMI";
        WaitDI diReset, 1;
        WaitDI diReset, 0;
        Reset doFalla;
        ExitCycle;
    ENDPROC

    ! ==== Contadores ====
    PROC ActualizarConteos(num res)
        Incr cntInspeccionadas;
        TEST res
        CASE RES_APROBADO:
            Incr cntAprobadas;
        CASE RES_RECHAZADO:
            Incr cntRechazadas;
        CASE RES_REPROCESO:
            Incr cntReproceso;
        ENDTEST
        TPWrite "Aprob/Rech/Repr: " + NumToStr(cntAprobadas,0) + "/" + NumToStr(cntRechazadas,0) + "/" + NumToStr(cntReproceso,0);
    ENDPROC

    ! Llamar desde el FlexPendant (Depurar > Llamar rutina) al iniciar las pruebas
    PROC ReiniciarContadores()
        cntInspeccionadas := 0;
        cntAprobadas := 0;
        cntRechazadas := 0;
        cntReproceso := 0;
        cntFallas := 0;
        cntSlot := [0,0,0];
        TPWrite "Contadores en cero";
    ENDPROC

    ! ==== Registro en el controlador: HOME:/E4_registro.csv ====
    PROC RegistrarCiclo(num res)
        VAR iodev ioLog;

        Open "HOME:" \File:="E4_registro.csv", ioLog \Append;
        Write ioLog, CDate() + ";" + CTime() + ";" + tblRecetas{nReceta}.codigo + ";" + sResultados{res} + ";" + NumToStr(tCicloUltimo, 2);
        Close ioLog;
    ERROR
        TPWrite "No se pudo escribir el registro";
        RETURN;
    ENDPROC

    PROC RegistrarFalla(num codigo, string texto)
        VAR iodev ioLog;

        Open "HOME:" \File:="E4_registro.csv", ioLog \Append;
        Write ioLog, CDate() + ";" + CTime() + ";" + tblRecetas{nReceta}.codigo + ";FALLA " + NumToStr(codigo, 0) + ";" + texto;
        Close ioLog;
    ERROR
        TPWrite "No se pudo escribir el registro";
        RETURN;
    ENDPROC

ENDMODULE
