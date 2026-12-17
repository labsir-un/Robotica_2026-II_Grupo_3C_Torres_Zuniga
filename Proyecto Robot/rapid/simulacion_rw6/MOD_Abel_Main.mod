MODULE MOD_Abel_Main
    ! ======================================================================
    ! Proyecto Final Robotica 2026-II - LabSIR
    ! Estacion 4: Inspeccion y entrega de producto
    ! ABB IRB 140 "Abel" + Pincher X100 P4
    !
    ! Secuencia (guia, seccion 5.4):
    !   1. Recibir el producto de E3 (protocolo de transferencia)
    !   2. P4 posiciona / gira la pieza en el fixture de inspeccion
    !   3. Vision: APROBADO / RECHAZADO / REPROCESO
    !   4. Abel deposita la pieza en la banda o en el contenedor
    !   5. Actualizar conteos, registro y autorizar el siguiente ciclo
    !
    ! Ordenes de la HMI por entradas digitales (en RobotStudio, con el
    ! Simulador de E/S): DI_01 START, DI_02 STOP, DI_03 RESET, DI_04 HOME,
    ! DI_05/DI_06 receta.
    ! bSimulacion = TRUE: E3, P4 y vision se simulan solos (confirmacion
    ! automatica y resultados de tblSimResultado en rotacion), para probar
    ! en RobotStudio sin el resto de la linea.
    ! bSimVision = TRUE: resultado de vision simulado (tabla). FALSE: camara
    ! USB real via Node-RED (Vision\inspeccion.py). Es independiente de
    ! bSimulacion: se puede usar la camara con E3 y P4 aun simulados.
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

    ! ---- Codigos de falla ----
    CONST num FALLA_PARO := 1;              ! STOP / perdida de autorizacion
    CONST num FALLA_TRANSFER := 2;          ! bloqueo de transferencia E3 -> E4
    CONST num FALLA_FIXTURE_OCUPADO := 3;   ! fixture ocupado
    CONST num FALLA_ZONA := 4;              ! violacion de zona compartida
    CONST num FALLA_P4 := 5;                ! Pincher P4 no responde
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
    VAR intnum intStop;                 ! interrupcion de STOP (DI_02) desde la HMI

    ! ---- Contadores (indicadores de la guia, seccion 11) ----
    PERS num cntInspeccionadas := 0;
    PERS num cntAprobadas := 0;
    PERS num cntRechazadas := 0;
    PERS num cntReproceso := 0;
    PERS num cntFallas := 0;
    PERS num cntSlot{6} := [0,0,0,0,0,0];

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

    ! ==== Un ciclo completo de la estacion 4 ====
    PROC CicloEstacion4()
        ! 1. Recepcion desde la estacion 3
        RecibirDeEstacion3;
        ClkReset clkCiclo;
        ClkStart clkCiclo;
        SetEstado EST_RUN;

        ! 2. P4 posiciona la pieza (Abel en HOME, fuera del fixture)
        AutorizarPincherP4;

        ! 3. Inspeccion
        nResultado := SolicitarInspeccion();
        TPWrite "Resultado: " + sResultados{nResultado};

        ! 4. Tomar la pieza y llevarla a su destino
        TomarDeFixture;
        DepositarSegunResultado nResultado;

        ! 5. Conteos, registro y liberacion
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
        Reset doP4Habilita;
        Reset doSolicVision;
        Reset doFalla;

        IF DOutput(doPinza) = 1 THEN
            TPWrite "La pinza esta cerrada: retire la pieza y active RESET";
            WaitDI diReset, 1;
            WaitDI diReset, 0;
            AbrirPinza;
        ENDIF

        IF bSimulacion THEN
            TPWrite "*** MODO SIMULACION: E3, P4 y vision simulados ***";
        ENDIF
        SetEstado EST_IDLE;
    ENDPROC

    ! ==== IDLE: esperar START (HOME se atiende mientras tanto) ====
    PROC EsperarOrdenInicio()
        VAR bool bStart;

        SetEstado EST_IDLE;
        TPWrite "IDLE: DI_01 = START, DI_04 = HOME";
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

    ! ==== Seleccion de receta (HMI por 2 bits: DI_05, DI_06) ====
    PROC LeerReceta()
        nReceta := DInput(diRecB0) + 2 * DInput(diRecB1) + 1;
        IF tblRecetas{nReceta}.codigo = "C0" THEN
            TPWrite "Receta C0 - Modo C (clasificacion)";
        ELSE
            TPWrite "Receta " + tblRecetas{nReceta}.codigo + " - Modo E (ensamble)";
        ENDIF
    ENDPROC

    ! ==== Continuar o detenerse al final de cada ciclo ====
    ! Ciclos continuos mientras no llegue STOP (DI_02)
    FUNC bool OtroCiclo()
        RETURN DInput(diStop) = 0;
    ENDFUNC

    ! ==== Tomar el producto del fixture de inspeccion ====
    PROC TomarDeFixture()
        VAR robtarget pAgarre;
        VAR bool bTO;

        VerificarP4Fuera;
        pAgarre := RelTool(Offs(pFixture, 0, 0, tblRecetas{nReceta}.zAgarre), 0, 0, 0 \Rz:=tblRecetas{nReceta}.rzAgarre);

        AbrirPinza;
        bAbelEnFixture := TRUE;
        MoveJ Offs(pAgarre, 0, 0, zAprox), vRapido, z20, tPinzaPVC \WObj:=wobjFixture;
        MoveL pAgarre, vFino, fine, tPinzaPVC \WObj:=wobjFixture;
        CerrarPinza;
        MoveL Offs(pAgarre, 0, 0, zAprox), vAprox, z10, tPinzaPVC \WObj:=wobjFixture;

        ! Confirmar que la pieza salio del fixture
        IF NOT bSimulacion THEN
            WaitDI diPzaFixture, 0 \MaxTime:=2 \TimeFlag:=bTO;
            IF bTO Falla FALLA_PICK, "Pick fallido: la pieza sigue en el fixture";
        ENDIF
        MoveAbsJ jHomeAbel, vRapido, fine, tPinzaPVC;
        bAbelEnFixture := FALSE;
    ENDPROC

    ! ==== Destino segun el resultado ====
    PROC DepositarSegunResultado(num res)
        TEST res
        CASE RES_APROBADO:
            IF tblRecetas{nReceta}.codigo = "C0" THEN
                ! Modo C: accesorio aprobado al contenedor de su categoria
                DejarEnSlot nClase;
            ELSE
                ! Modo E: estructura aprobada a la banda de producto terminado
                DejarEnBanda;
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

        TPWrite "Depositando en contenedor " + sSlots{k};
        ! Pinza girada 180 grados sobre su eje: la herramienta esta inclinada 30 grados
        ! respecto a la brida y, con la orientacion del fixture, la muneca cae en
        ! singularidad (eje 5 ~ 0) en los contenedores de la columna x = 0.
        pSlot := RelTool(Offs(pSlotBase, tblSlots{k,1}, tblSlots{k,2}, zSoltar), 0, 0, 0 \Rz:=180);
        MoveAbsJ jSobreContenedores, vRapido, z50, tPinzaPVC;
        MoveJ Offs(pSlot, 0, 0, zAprox), vRapido, z20, tPinzaPVC \WObj:=wobjContenedores;
        MoveL pSlot, vAprox, fine, tPinzaPVC \WObj:=wobjContenedores;
        AbrirPinza;
        MoveL Offs(pSlot, 0, 0, zAprox), vAprox, z10, tPinzaPVC \WObj:=wobjContenedores;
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
        IF ERRNO = ERR_ROBLIMIT OR ERRNO = ERR_OUTSIDE_REACH THEN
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
        Reset doP4Habilita;
        Reset doSolicVision;
        nFalla := codigo;
        sFalla := texto;
        Incr cntFallas;
        SetEstado EST_FAULT;
        Set doFalla;
        TPWrite "FALLA " + NumToStr(codigo, 0) + ": " + texto;
        RegistrarFalla codigo, texto;

        ! Reinicio solo despues de restablecer la condicion segura
        TPWrite "Corrija la causa y active RESET (DI_03)";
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
        cntSlot := [0,0,0,0,0,0];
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
