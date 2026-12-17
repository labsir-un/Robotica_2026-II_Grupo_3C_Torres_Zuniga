param([string]$OutDir)
$ErrorActionPreference = 'Stop'
$src = Get-Content -Raw "$PSScriptRoot\SmGen.cs"
Add-Type -TypeDefinition $src -ReferencedAssemblies System.Windows.Forms, System.Runtime.Serialization -Language CSharp

New-Item -ItemType Directory -Force $OutDir | Out-Null
$g = New-Object SmGen 'HMI_Abel', 'MainScreen'
$g.Begin()
$T = 'T_ROB1'; $MM = 'MOD_Abel_Main'

$g.Label('lblTitulo', $null, 'ESTACION 4 - ABB IRB 140 "ABEL"', 10, 2, 620, 26, 'Font12b')

# ---- Mando ----
$g.Group('grpMando', 'Mando', 8, 30, 304, 150)
$g.Button('btnStart', 'grpMando', 'START', 8, 25, 92, 50)
$g.Button('btnHome',  'grpMando', 'HOME',  106, 25, 92, 50)
$g.Button('btnReset', 'grpMando', 'RESET', 204, 25, 92, 50)
$g.Button('btnStop',  'grpMando', 'STOP',  8, 85, 140, 50)
$g.Button('btnQuitarStop', 'grpMando', 'Quitar STOP', 156, 85, 140, 50)
# START, HOME y RESET: pulsadores (1 mientras se mantiene presionado)
$g.Handler('btnStart', 'MouseDown', $true, 'set:HMI_START')
$g.Handler('btnStart', 'MouseUp',   $true, 'reset:HMI_START')
$g.Handler('btnHome',  'MouseDown', $true, 'set:HMI_HOME')
$g.Handler('btnHome',  'MouseUp',   $true, 'reset:HMI_HOME')
$g.Handler('btnReset', 'MouseDown', $true, 'set:HMI_RESET')
$g.Handler('btnReset', 'MouseUp',   $true, 'reset:HMI_RESET')
# STOP queda enclavado hasta "Quitar STOP"
$g.Handler('btnStop', 'Click', $false, 'set:HMI_STOP')
$g.Handler('btnQuitarStop', 'Click', $false, 'reset:HMI_STOP')

# ---- Receta ----
$g.Group('grpReceta', 'Receta (antes de START)', 8, 185, 304, 112)
$g.Button('btnC0', 'grpReceta', 'C0', 8, 25, 68, 44)
$g.Button('btnE1', 'grpReceta', 'E1', 82, 25, 68, 44)
$g.Button('btnE2', 'grpReceta', 'E2', 156, 25, 68, 44)
$g.Button('btnE3', 'grpReceta', 'E3', 230, 25, 68, 44)
$g.Handler('btnC0', 'Click', $false, 'reset:HMI_REC0', 'reset:HMI_REC1')
$g.Handler('btnE1', 'Click', $false, 'set:HMI_REC0', 'reset:HMI_REC1')
$g.Handler('btnE2', 'Click', $false, 'reset:HMI_REC0', 'set:HMI_REC1')
$g.Handler('btnE3', 'Click', $false, 'set:HMI_REC0', 'set:HMI_REC1')
$g.Led('ledRecB0', 'grpReceta', 'bit0 (REC0)', 8, 74, 140, 32, 'HMI_REC0')
$g.Led('ledRecB1', 'grpReceta', 'bit1 (REC1)', 156, 74, 140, 32, 'HMI_REC1')

# ---- Estado ----
$g.Group('grpEstado', 'Estado', 320, 30, 312, 150)
$g.Label('lblEstado', 'grpEstado', 'Estado:', 8, 24, 70, 24, 'Font10b')
$g.NumRapid('numEstado', 'grpEstado', 80, 20, 60, 34, $T, $MM, 'nEstado')
$g.Label('lblLeyenda', 'grpEstado', '0 IDLE 1 READY 2 RUN 3 WAIT 4 FAULT 5 DONE', 146, 18, 160, 40, 'Font9b')
$g.Led('ledStop',  'grpEstado', 'STOP',  8, 62, 145, 32, 'HMI_STOP')
$g.Led('ledFalla', 'grpEstado', 'FALLA', 160, 62, 145, 32, 'HMI_FALLA')
$g.Led('ledPinza', 'grpEstado', 'Pinza cerrada', 8, 104, 145, 32, 'HMI_PINZA')
$g.Led('ledCiclo', 'grpEstado', 'Ciclo OK', 160, 104, 145, 32, 'HMI_CICLO')

# ---- Conteos ----
$g.Group('grpConteos', 'Conteos', 320, 185, 312, 160)
$rows = @(
  @('Inspecc.', 'cntInspeccionadas'), @('Aprob.', 'cntAprobadas'), @('Rechaz.', 'cntRechazadas'),
  @('Reproc.', 'cntReproceso'), @('Fallas', 'cntFallas'), @('Ciclo s', 'tCicloUltimo'))
for ($i = 0; $i -lt $rows.Count; $i++) {
  $col = [math]::Floor($i / 3); $r = $i % 3
  $x = 6 + 154 * $col; $y = 22 + 44 * $r
  $g.Label("lbl$($rows[$i][1])", 'grpConteos', $rows[$i][0], $x, $y + 8, 70, 24, 'Font9b')
  $g.NumRapid("num$($rows[$i][1])", 'grpConteos', $x + 72, $y, 76, 36, $T, $MM, $rows[$i][1])
}

# ---- Ultima falla ----
$g.Label('lblFallaTit', $null, 'Ultima falla:', 10, 302, 110, 24, 'Font10b')
$g.LabelRapid('lblFalla', $null, 10, 324, 302, 30, $T, $MM, 'sFalla')

$cu = $g.Finish('Estacion 4 - Abel')
[SmGen]::Save($cu, (Join-Path $OutDir 'MainScreen.view'))

# C# para revisar / compilar
$p = New-Object Microsoft.CSharp.CSharpCodeProvider
$sw = New-Object IO.StringWriter
$p.GenerateCodeFromCompileUnit($cu, $sw, (New-Object System.CodeDom.Compiler.CodeGeneratorOptions))
[IO.File]::WriteAllText((Join-Path $OutDir 'MainScreen.view.cs'), $sw.ToString())
"OK"

