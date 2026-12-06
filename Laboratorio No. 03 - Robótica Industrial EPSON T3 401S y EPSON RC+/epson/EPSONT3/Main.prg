' =====================================================================
'  Robotica 2026-II - Laboratorio No. 03 - LabSIR
'  EPSON T3-401S + EPSON RC+ 7.0 (SPEL+)
'
'  Dos huevos arrancan en esquinas opuestas de una cubeta de 6x5 y,
'  moviendose por turnos (A, B, A, B...), recorren las 30 celdas con
'  saltos de caballo de ajedrez. Gripper de vacio con ventosa.
'
'  Ruta: huevo A camina la primera mitad hacia adelante y el huevo B la
'  segunda mitad hacia atras (14 saltos cada uno, ninguna celda repetida).
'  El programa la vuelve a validar antes de mover el robot.
'
'  Funciones de arranque (se eligen en la ventana Run de RC+):
'    main   -> rutina completa del caballo (28 saltos)
'    main1  -> recorre las 30 celdas sin huevos (revisa la cubeta)
'    main2  -> demostracion del gripper con un huevo (video del gripper)
'    main3  -> devuelve los huevos a las esquinas para repetir la rutina
'    main4  -> CALIBRACION DE Z: baja a la celda (1,1) con AjusteZ aplicado
'
'  Puntos que hay que ensenar (Jog & Teach, Tool 0, todos en Righty y con
'  la ventosa apenas apoyada sobre la punta del huevo):
'    P0 = reposo, por fuera de la cubeta y alto
'    P1 = celda (columna 1, fila 1)  -> esquina inicial del huevo A
'    P2 = celda (columna 6, fila 1)  -> sobre el lado LARGO (6 huecos)
'    P3 = celda (columna 1, fila 5)  -> sobre el lado CORTO (5 huecos)
'  La celda (6,5), donde arranca el huevo B, queda en diagonal a P1.
'  P10 se usa como punto de trabajo y se sobrescribe (no ensenarlo).
'
'  AJUSTE DE Z (AjusteZ, en mm):
'    En el T3 el Z va de 0 (arriba) a negativo (abajo).
'    AjusteZ > 0  -> la ventosa agarra/suelta MAS ARRIBA que lo ensenado
'    AjusteZ < 0  -> la ventosa agarra/suelta MAS ABAJO  que lo ensenado
'    Es Global Preserve: conserva su valor aunque se cierre el proyecto.
'    Se cambia desde la Command Window:   AjusteZ = -1.5
' =====================================================================

' ---------- E/S digitales del gripper ----------
#define DO_VACIO 9     ' salida 9: electrovalvula del eyector de vacio
#define DO_SOPLO 9     ' (solo si se usa soplo; ajustar a otra salida)
#define DI_VACIO 9     ' entrada 9: vacuostato
#define USAR_SOPLO 0     ' 1 = dar un pulso de soplo al soltar
#define USAR_SENSOR 0     ' 1 = confirmar el agarre con DI 9 (poner 0 si no hay vacuostato)

' ---------- Cubeta y ruta ----------
#define COLS 6     ' huecos sobre P1->P2 (lado largo)
#define FILAS 5     ' huecos sobre P1->P3 (lado corto)
#define N_MOV 14    ' saltos por huevo (15 celdas cada uno)

' ---------- Alturas en mm (Z sube hacia 0 en el T3) ----------
#define ALTURA_PASO 80    ' altura del arco de Jump sobre la punta de los huevos
#define APROX 25    ' altura desde la que se baja despacio en linea recta
#define DZ_SOLTAR 2     ' suelta el huevo 2 mm arriba del punto de agarre
#define LIM_AJUSTE_Z 10    ' |AjusteZ| maximo permitido (mm), por seguridad

' ---------- Velocidades y tiempos ----------
#define POTENCIA_ALTA 0    ' 0 = Power Low (primeras pruebas), 1 = Power High
#define VEL_PTP 30    ' Speed (%) para Jump/Go
#define ACC_PTP 30    ' Accel (%)
#define VEL_FINA 30    ' SpeedS (mm/s) para bajar y subir sobre la celda
#define ACC_FINA 200   ' AccelS (mm/s2)
#define T_AGARRE 0.6   ' s para que el vacio sujete el huevo (sin sensor)
#define T_SOLTAR 0.5   ' s para que el huevo se suelte
#define T_SOPLO 0.15  ' s del pulso de soplo
#define T_SENSOR 2.0   ' s maximos esperando el vacuostato

' ---------- Codigos de error de usuario ----------
#define ERR_RUTA 8001
#define ERR_VACIO 8002
#define ERR_ALTURA 8003
#define ERR_OCUPADA 8004

' Tamanos escritos a mano: 14 = N_MOV, 6 = COLS, 5 = FILAS (indices desde 0)
Global Integer ColA(14), FilA(14)
Global Integer ColB(14), FilB(14)
Global Boolean Ocupada(6, 5)
Global Real ZSegura
Global Preserve Real AjusteZ          ' ajuste fino de Z (mm), + sube / - baja

' =====================================================================
'  main: rutina completa con salto de caballo
' =====================================================================
Function main
    Integer k

    Call Preparar
    Call CargarRuta
    If Not RutaValida Then
        Print "La ruta no cumple las reglas; no se mueve el robot."
        Error ERR_RUTA
    EndIf

    ' Estado inicial de la cubeta: solo las dos esquinas tienen huevo
    Call VaciarCubeta
    Ocupada(ColA(0), FilA(0)) = True
    Ocupada(ColB(0), FilB(0)) = True

    Print "Inicio: huevo A en (", ColA(0), ",", FilA(0), ")  huevo B en (", ColB(0), ",", FilB(0), ")"
    Call IrReposo

    For k = 1 To N_MOV
        Call MoverHuevo("A", k, ColA(k - 1), FilA(k - 1), ColA(k), FilA(k))
        Call MoverHuevo("B", k, ColB(k - 1), FilB(k - 1), ColB(k), FilB(k))
    Next k

    Call IrReposo
    Print "Recorrido completo: 30 celdas visitadas con ", 2 * N_MOV, " saltos de caballo."
Fend

' =====================================================================
'  main1: pasa por encima de las 30 celdas sin agarrar nada
'  (para revisar P1, P2 y P3 antes de poner los huevos)
' =====================================================================
Function main1
    Integer c, f

    Call Preparar
    Call IrReposo
    For f = 1 To FILAS
        For c = 1 To COLS
            Call PuntoCelda(c, f)
            Call SaltarSobreP10
            Print "Celda (", c, ",", f, ")"
            Wait 0.4
        Next c
    Next f
    Call IrReposo
Fend

' =====================================================================
'  main2: demostracion del gripper (para el video)
'  Levanta el huevo de la celda (1,1), lo sostiene, lo pasea y lo devuelve.
' =====================================================================
Function main2
    Call Preparar
    Call IrReposo

    Call Agarrar(1, 1)
    Call PuntoCelda(1, 1)
    Go P10 :Z(ZSegura)
    Print "Huevo sujeto; se sostiene 3 s."
    Wait 3.0
    Go P10 :Z(ZSegura) +X(40)
    Go P10 :Z(ZSegura) +Y(40)
    Go P10 :Z(ZSegura)
    Wait 1.0
    Call Soltar(1, 1)

    Call IrReposo
Fend

' =====================================================================
'  main3: devuelve los huevos a sus esquinas despues de la rutina
'  (movimiento libre, no es parte del recorrido del caballo)
' =====================================================================
Function main3
    Call Preparar
    Call CargarRuta
    Call VaciarCubeta
    Ocupada(ColA(N_MOV), FilA(N_MOV)) = True
    Ocupada(ColB(N_MOV), FilB(N_MOV)) = True

    Call IrReposo
    Call Agarrar(ColA(N_MOV), FilA(N_MOV))
    Call Soltar(ColA(0), FilA(0))
    Call Agarrar(ColB(N_MOV), FilB(N_MOV))
    Call Soltar(ColB(0), FilB(0))
    Call IrReposo
    Print "Huevos de nuevo en (", ColA(0), ",", FilA(0), ") y (", ColB(0), ",", FilB(0), ")."
Fend

' =====================================================================
'  main4: calibracion de Z (sin huevo, sin vacio)
'  Baja a la celda (1,1) a la altura real de agarre (ensenado + AjusteZ),
'  espera 5 s para mirar a ojo la ventosa y sube. Repetir cambiando
'  AjusteZ desde la Command Window hasta que la ventosa apenas toque.
' =====================================================================
Function main4
    Call Preparar
    Call IrReposo
    Call PuntoCelda(1, 1)
    Call SaltarSobreP10
    Move P10
    Print "AjusteZ = ", AjusteZ, " mm  ->  Z de agarre = ", CZ(P10), " mm. Esperando 5 s."
    Wait 5.0
    Move P10 +Z(APROX)
    Call IrReposo
Fend

' =====================================================================
'  Configuracion comun
' =====================================================================
Function Preparar
    Real zMax

    Motor On
    If POTENCIA_ALTA = 1 Then
        Power High
    Else
        Power Low
    EndIf
    Tool 0
    Speed VEL_PTP
    Accel ACC_PTP, ACC_PTP
    SpeedS VEL_FINA
    AccelS ACC_FINA

    Off DO_VACIO
    If USAR_SOPLO = 1 Then Off DO_SOPLO

    ' Limite de seguridad del ajuste de Z
    If Abs(AjusteZ) > LIM_AJUSTE_Z Then
        Print "AjusteZ = ", AjusteZ, " mm supera el limite de ", LIM_AJUSTE_Z, " mm."
        Error ERR_ALTURA
    EndIf

    ' Cubeta de 6 columnas (P1->P2) por 5 filas (P1->P3)
    Pallet 1, P1, P2, P3, COLS, FILAS

    ' Altura del arco de Jump: por encima de la celda mas alta de la cubeta
    zMax = CZ(P1)
    If CZ(P2) > zMax Then zMax = CZ(P2)
    If CZ(P3) > zMax Then zMax = CZ(P3)
    If AjusteZ > 0 Then zMax = zMax + AjusteZ
    ZSegura = zMax + ALTURA_PASO
    If ZSegura > 0 Then
        Print "La cubeta esta muy alta: faltan ", ZSegura, " mm de carrera en Z para pasar por encima de los huevos."
        Error ERR_ALTURA
    EndIf
Fend

Function VaciarCubeta
    Integer c, f
    For c = 1 To COLS
        For f = 1 To FILAS
            Ocupada(c, f) = False
        Next f
    Next c
Fend

' P10 = centro de la celda (c,f) con el ajuste de Z aplicado
Function PuntoCelda(c As Integer, f As Integer)
    P10 = Pallet(1, c, f)
    P10 = P10 :Z(CZ(P10) + AjusteZ)
Fend

' Jump con la Z actual por debajo del arco: SPEL+ da error 4005 si el robot
' esta mas alto que LimZ, asi que el arco es ZSegura o la Z actual si es mayor.
Function SaltarSobreP10
    Real zArco
    zArco = ZSegura
    If CZ(Here) > zArco Then zArco = CZ(Here)
    Jump P10 +Z(APROX) LimZ zArco
Fend

Function IrReposo
    Real zArco
    zArco = ZSegura
    If CZ(Here) > zArco Then zArco = CZ(Here)
    If CZ(P0) > zArco Then zArco = CZ(P0)
    Jump P0 LimZ zArco
Fend

' =====================================================================
'  Un salto de caballo: agarra el huevo en (c0,f0) y lo deja en (c1,f1)
' =====================================================================
Function MoverHuevo(nombre$ As String, k As Integer, c0 As Integer, f0 As Integer, c1 As Integer, f1 As Integer)
    If Not EsCaballo(c0, f0, c1, f1) Then
        Print "Huevo ", nombre$, ", salto ", k, ": (", c0, ",", f0, ") -> (", c1, ",", f1, ") no es salto de caballo."
        Error ERR_RUTA
    EndIf
    If Ocupada(c1, f1) Then
        Print "Huevo ", nombre$, ", salto ", k, ": la celda (", c1, ",", f1, ") esta ocupada."
        Error ERR_OCUPADA
    EndIf

    Print "Salto ", k, " huevo ", nombre$, ": (", c0, ",", f0, ") -> (", c1, ",", f1, ")"
    Call Agarrar(c0, f0)
    Call Soltar(c1, f1)
Fend

' Baja sobre la celda, prende el vacio y sube con el huevo
Function Agarrar(c As Integer, f As Integer)
    Call PuntoCelda(c, f)
    Call SaltarSobreP10                   ' arco por encima de los demas huevos
    Move P10                              ' baja despacio en linea recta
    On DO_VACIO
    If USAR_SENSOR = 1 Then
        Wait Sw(DI_VACIO) = On, T_SENSOR  ' sigue al cumplirse o al vencer el tiempo
        If TW = True Then
            Off DO_VACIO
            Move P10 +Z(APROX)
            Print "No hay vacio en la celda (", c, ",", f, "): revisar huevo, ventosa, aire y AjusteZ."
            Error ERR_VACIO
        EndIf
    Else
        Wait T_AGARRE
    EndIf
    Move P10 +Z(APROX)                    ' sube recto antes del arco
    Ocupada(c, f) = False
Fend

' Baja con el huevo sobre la celda, apaga el vacio y sube vacio
Function Soltar(c As Integer, f As Integer)
    Call PuntoCelda(c, f)
    Call SaltarSobreP10                   ' el huevo cuelga: el arco ya lo tiene en cuenta
    Move P10 +Z(DZ_SOLTAR)
    Off DO_VACIO
    If USAR_SOPLO = 1 Then
        On DO_SOPLO
        Wait T_SOPLO
        Off DO_SOPLO
    EndIf
    Wait T_SOLTAR
    Move P10 +Z(APROX)
    Ocupada(c, f) = True
Fend

' =====================================================================
'  Reglas del recorrido
' =====================================================================
Function EsCaballo(c0 As Integer, f0 As Integer, c1 As Integer, f1 As Integer) As Boolean
    ' Salto en L: 1 y 2 casillas (en cualquier orden)  <=>  |dc| * |df| = 2
    If Abs(c1 - c0) * Abs(f1 - f0) = 2 Then
        EsCaballo = True
    Else
        EsCaballo = False
    EndIf
Fend

Function DentroCubeta(c As Integer, f As Integer) As Boolean
    If c >= 1 And c <= COLS And f >= 1 And f <= FILAS Then
        DentroCubeta = True
    Else
        DentroCubeta = False
    EndIf
Fend

' Revisa la ruta completa sin mover el robot: celdas dentro de la cubeta,
' saltos de caballo, ninguna celda repetida y las 30 cubiertas.
Function RutaValida As Boolean
    Boolean visto(6, 5)                   ' 6 = COLS, 5 = FILAS
    Integer k, c, f, nuevas

    RutaValida = False
    For c = 1 To COLS
        For f = 1 To FILAS
            visto(c, f) = False
        Next f
    Next c

    nuevas = 0
    For k = 0 To N_MOV
        If (Not DentroCubeta(ColA(k), FilA(k))) Or (Not DentroCubeta(ColB(k), FilB(k))) Then
            Print "Paso ", k, ": celda fuera de la cubeta."
            Exit Function
        EndIf
        If k > 0 Then
            If Not EsCaballo(ColA(k - 1), FilA(k - 1), ColA(k), FilA(k)) Then
                Print "Huevo A, salto ", k, ": no es salto de caballo."
                Exit Function
            EndIf
            If Not EsCaballo(ColB(k - 1), FilB(k - 1), ColB(k), FilB(k)) Then
                Print "Huevo B, salto ", k, ": no es salto de caballo."
                Exit Function
            EndIf
        EndIf
        If visto(ColA(k), FilA(k)) Then
            Print "Huevo A, paso ", k, ": la celda ya se habia usado."
            Exit Function
        EndIf
        visto(ColA(k), FilA(k)) = True
        If visto(ColB(k), FilB(k)) Then
            Print "Huevo B, paso ", k, ": la celda ya se habia usado."
            Exit Function
        EndIf
        visto(ColB(k), FilB(k)) = True
        nuevas = nuevas + 2
    Next k

    If nuevas <> COLS * FILAS Then
        Print "La ruta cubre ", nuevas, " de ", COLS * FILAS, " celdas."
        Exit Function
    EndIf
    RutaValida = True
Fend

' =====================================================================
'  Ruta precalculada
' =====================================================================
Function CargarRuta
    ' Huevo A arranca en (1,1) y el huevo B en (6,5); 14 saltos cada uno
    ColA(0) = 1
    FilA(0) = 1
    ColB(0) = 6
    FilB(0) = 5
    ' salto 1: A (2,3)  B (5,3)
    ColA(1) = 2
    FilA(1) = 3
    ColB(1) = 5
    FilB(1) = 3
    ' salto 2: A (1,5)  B (6,1)
    ColA(2) = 1
    FilA(2) = 5
    ColB(2) = 6
    FilB(2) = 1
    ' salto 3: A (3,4)  B (4,2)
    ColA(3) = 3
    FilA(3) = 4
    ColB(3) = 4
    FilB(3) = 2
    ' salto 4: A (5,5)  B (2,1)
    ColA(4) = 5
    FilA(4) = 5
    ColB(4) = 2
    FilB(4) = 1
    ' salto 5: A (6,3)  B (3,3)
    ColA(5) = 6
    FilA(5) = 3
    ColB(5) = 3
    FilB(5) = 3
    ' salto 6: A (5,1)  B (5,4)
    ColA(6) = 5
    FilA(6) = 1
    ColB(6) = 5
    FilB(6) = 4
    ' salto 7: A (3,2)  B (6,2)
    ColA(7) = 3
    FilA(7) = 2
    ColB(7) = 6
    FilB(7) = 2
    ' salto 8: A (1,3)  B (4,1)
    ColA(8) = 1
    FilA(8) = 3
    ColB(8) = 4
    FilB(8) = 1
    ' salto 9: A (2,5)  B (2,2)
    ColA(9) = 2
    FilA(9) = 5
    ColB(9) = 2
    FilB(9) = 2
    ' salto 10: A (4,4)  B (1,4)
    ColA(10) = 4
    FilA(10) = 4
    ColB(10) = 1
    FilB(10) = 4
    ' salto 11: A (5,2)  B (3,5)
    ColA(11) = 5
    FilA(11) = 2
    ColB(11) = 3
    FilB(11) = 5
    ' salto 12: A (6,4)  B (4,3)
    ColA(12) = 6
    FilA(12) = 4
    ColB(12) = 4
    FilB(12) = 3
    ' salto 13: A (4,5)  B (3,1)
    ColA(13) = 4
    FilA(13) = 5
    ColB(13) = 3
    FilB(13) = 1
    ' salto 14: A (2,4)  B (1,2)
    ColA(14) = 2
    FilA(14) = 4
    ColB(14) = 1
    FilB(14) = 2
Fend

