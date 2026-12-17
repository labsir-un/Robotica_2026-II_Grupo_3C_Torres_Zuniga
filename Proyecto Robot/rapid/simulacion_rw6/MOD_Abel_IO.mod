MODULE MOD_Abel_IO
    ! ======================================================================
    ! Estacion 4 - ABB IRB 140 "Abel"
    ! Senales de E/S, protocolo de transferencia, exclusion mutua con P4,
    ! vision y control de la banda transportadora (logica del Lab 1).
    !
    ! El programa usa nombres logicos (alias). La tabla de ConfigurarIO
    ! los asocia a las senales fisicas del IRC5: si cambia el cableado
    ! solo se edita esa tabla (ver 03_configuracion_io/mapa_io.md).
    ! ======================================================================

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
    ! ---- Entradas (Pincher P4) ----
    VAR signaldi diP4Hecho;         ! P4 termino de posicionar la pieza
    VAR signaldi diP4Fuera;         ! P4 en reposo fuera de la zona compartida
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
    VAR signaldo doP4Habilita;      ! autorizacion de zona para el Pincher P4
    VAR signaldo doSolicVision;     ! disparo de captura de inspeccion
    VAR signaldo doPinza;           ! 1 = cerrar pinza, 0 = abrir
    VAR signaldo doCicloOK;         ! pulso de ciclo terminado (contador HMI)
    VAR signaldo doFalla;           ! estacion en FAULT
    VAR signaldo doBandaAvance;     ! banda hacia adelante (FWD_Conveyor del Lab 1)
    VAR signaldo doBandaRetro;      ! banda hacia atras (BWD_Conveyor del Lab 1)

    ! ---- Banderas ----
    PERS bool bAbelEnBanda := FALSE;    ! TRUE cuando Abel ocupa la zona de la banda
    PERS bool bAbelEnFixture := FALSE;  ! TRUE cuando Abel ocupa la zona del fixture

    ! ==== Tabla de asignacion: senal fisica -> nombre logico ====
    PROC ConfigurarIO()
        ! AliasIO necesita el nombre en una variable (parametro REF)
        VAR string s;

        s := "DI_01"; AliasIO s, diStart;
        s := "DI_02"; AliasIO s, diStop;
        s := "DI_03"; AliasIO s, diReset;
        s := "DI_04"; AliasIO s, diHome;
        s := "DI_05"; AliasIO s, diRecB0;
        s := "DI_06"; AliasIO s, diRecB1;
        s := "DI_07"; AliasIO s, diE3Solicita;
        s := "DI_08"; AliasIO s, diPzaFixture;
        s := "DI_09"; AliasIO s, diP4Hecho;
        s := "DI_10"; AliasIO s, diP4Fuera;
        s := "DI_11"; AliasIO s, diVisionOK;
        s := "DI_12"; AliasIO s, diVisB0;
        s := "DI_13"; AliasIO s, diVisB1;
        s := "DI_14"; AliasIO s, diClsB0;
        s := "DI_15"; AliasIO s, diClsB1;

        s := "DO_01"; AliasIO s, doEst0;
        s := "DO_02"; AliasIO s, doEst1;
        s := "DO_03"; AliasIO s, doEst2;
        s := "DO_04"; AliasIO s, doE4Libre;
        s := "DO_05"; AliasIO s, doE4Acuse;
        s := "DO_06"; AliasIO s, doP4Habilita;
        s := "DO_07"; AliasIO s, doSolicVision;
        s := "DO_08"; AliasIO s, doPinza;
        s := "DO_09"; AliasIO s, doCicloOK;
        s := "DO_10"; AliasIO s, doFalla;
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

    ! ==== Protocolo de transferencia E3 -> E4 (guia, seccion 6.2) ====
    ! 1. Solicitud de entrega (E3)   2. Confirmacion de receptor libre (E4)
    ! 3. Transferencia (E3)          4. Acuse de pieza presente (E4)
    ! 5. Liberacion de zona (E3)
    PROC RecibirDeEstacion3()
        SetEstado EST_WAIT;
        TPWrite "Esperando solicitud de entrega de E3";
        EsperarExterna diE3Solicita, 1, "E3 solicita entrega", 0, FALLA_TRANSFER;

        ! Solo se autoriza si el fixture esta vacio y nadie ocupa la zona
        ! En RAPID NOT tiene menor prioridad que AND: van los parentesis
        IF (NOT bSimulacion) AND (DInput(diPzaFixture) = 1) THEN
            Falla FALLA_FIXTURE_OCUPADO, "Fixture ocupado antes de recibir";
        ENDIF
        IF bAbelEnFixture THEN
            Falla FALLA_ZONA, "Abel dentro de la zona del fixture";
        ENDIF
        VerificarP4Fuera;

        Set doE4Libre;
        EsperarExterna diPzaFixture, 1, "Pieza presente en fixture", tMaxTransfer, FALLA_TRANSFER;
        Reset doE4Libre;

        Set doE4Acuse;
        EsperarExterna diE3Solicita, 0, "E3 libero la zona", tMaxTransfer, FALLA_TRANSFER;
        Reset doE4Acuse;
        TPWrite "Transferencia E3 -> E4 confirmada";
    ENDPROC

    ! ==== Exclusion mutua Abel / Pincher P4 en el fixture ====
    PROC VerificarP4Fuera()
        IF DOutput(doP4Habilita) = 1 THEN
            Falla FALLA_ZONA, "P4 sigue habilitado en la zona";
        ENDIF
        IF (NOT bSimulacion) AND (DInput(diP4Fuera) = 0) THEN
            Falla FALLA_ZONA, "P4 no esta fuera de la zona";
        ENDIF
    ENDPROC

    PROC AutorizarPincherP4()
        ! Abel debe estar fuera del fixture antes de habilitar a P4
        IF bAbelEnFixture THEN
            Falla FALLA_ZONA, "Abel ocupa el fixture: P4 no se habilita";
        ENDIF
        TPWrite "P4: posicionar la pieza para inspeccion";
        Set doP4Habilita;
        EsperarExterna diP4Hecho, 1, "P4 posiciono la pieza", tMaxP4, FALLA_P4;
        Reset doP4Habilita;
        EsperarExterna diP4Fuera, 1, "P4 fuera de la zona", tMaxP4, FALLA_P4;
    ENDPROC

    ! ==== Inspeccion por vision ====
    ! Devuelve RES_APROBADO, RES_RECHAZADO o RES_REPROCESO y deja la clase
    ! detectada (1..4) en nClase para el modo C.
    FUNC num SolicitarInspeccion()
        VAR num res;
        VAR num k;
        VAR bool bTO;

        TPWrite "Solicitando inspeccion por vision";
        IF bSimVision THEN
            ! Resultados en rotacion para recorrer todos los destinos
            k := (cntInspeccionadas MOD Dim(tblSimResultado, 1)) + 1;
            res := tblSimResultado{k, 1};
            nClase := tblSimResultado{k, 2};
            WaitTime 0.5;
            RETURN res;
        ENDIF

        ! Handshake con Node-RED: DO_07 se mantiene en 1 hasta que llega DI_11
        ! (un pulso corto se perderia: Node-RED lee por OPC UA cada 0,5 s)
        IF DInput(diVisionOK) = 1 THEN
            WaitDI diVisionOK, 0 \MaxTime:=3 \TimeFlag:=bTO;
            IF bTO Falla FALLA_VISION, "DI_11 sigue en 1 (vision sin reiniciar)";
        ENDIF
        Set doSolicVision;
        WaitDI diVisionOK, 1 \MaxTime:=tMaxVision \TimeFlag:=bTO;
        Reset doSolicVision;
        IF bTO Falla FALLA_VISION, "Vision sin respuesta";

        res := DInput(diVisB0) + 2 * DInput(diVisB1);
        IF res = RES_NINGUNO Falla FALLA_VISION, "Resultado de vision no valido";
        nClase := DInput(diClsB0) + 2 * DInput(diClsB1) + 1;
        RETURN res;
    ENDFUNC

    ! ==== Pinza ====
    PROC CerrarPinza()
        Set doPinza;
        WaitTime tPinza;
        GripLoad loadPVC;
    ENDPROC

    PROC AbrirPinza()
        Reset doPinza;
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

ENDMODULE
