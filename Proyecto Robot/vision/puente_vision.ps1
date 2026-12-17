<#
  Puente camara <-> ABB (Estacion 4, Abel, RobotWare 5.15)

  Abel pone VIS_SOLICITA = 1  ->  este programa toma la foto (vision_servidor.py),
  escribe el codigo de la pieza en VIS_B0, VIS_B1, CLS_B0, CLS_B1 y pone VIS_OK = 1.
  Cuando Abel baja VIS_SOLICITA, se baja VIS_OK. (Handshake de SolicitarInspeccion.)
  Codigo: NADA 0, UNION 1, CODO 2, TEE 3, TUBO 4, E1 5, E2 6, E3 7,
          E1_INC 8, E2_INC 9, E3_INC 10, VARIAS 11.

  Debe correr con PowerShell de 32 bits (la libreria de ABB es de 32 bits):
    Iniciar_puente_vision.bat                      (robot real IRC5_ABEL, camara 1)
    ...\SysWOW64\...\powershell.exe -File puente_vision.ps1 -Controlador Abel_RW515 -Carpeta fotos_calibracion
  En Abel: bSimVision := FALSE para usar la camara real.
#>
param(
  [string]$Controlador = "IRC5_ABEL",
  [int]$Camara = 1,
  [string]$Carpeta = ""
)
$ErrorActionPreference = "Stop"
$aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
$bin = "C:\Program Files (x86)\ABB\RobotStudio 2025\Bin"
if ([IntPtr]::Size -ne 4) { Write-Host "Ejecute con PowerShell de 32 bits (Iniciar_puente_vision.bat)"; exit 1 }

$global:busy = @{}
[AppDomain]::CurrentDomain.add_AssemblyResolve({ param($s, $e)
  $n = ($e.Name -split ',')[0]
  if ($n -like '*.resources' -or $global:busy[$n]) { return $null }
  $p = Join-Path $bin "$n.dll"
  if (Test-Path $p) { $global:busy[$n] = $true; return [Reflection.Assembly]::LoadFile($p) }
  return $null })
[void][Reflection.Assembly]::LoadFrom("$bin\ABB.Robotics.Controllers.PC.dll")

function Log($t) { Write-Host ("{0:HH:mm:ss}  {1}" -f (Get-Date), $t) }

# ---------- conectar SOLO al controlador pedido ----------
$ns = New-Object ABB.Robotics.Controllers.Discovery.NetworkScanner
if ($Controlador -eq "IRC5_ABEL") { [ABB.Robotics.Controllers.Discovery.NetworkScanner]::AddRemoteController("192.168.0.102") 2>$null }
$ns.Scan(); Start-Sleep 2; $ns.Scan()
$ci = $null
foreach ($x in $ns.Controllers) {
  if ($x.SystemName -ne $Controlador) { continue }
  if ($Controlador -eq "IRC5_ABEL" -and ($x.IsVirtual -or $x.ControllerName -ne "140-102228")) { continue }
  $ci = $x
}
if (-not $ci) { Log "NO SE ENCONTRO $Controlador en la red"; exit 1 }
$c = [ABB.Robotics.Controllers.ControllerFactory]::CreateFrom($ci)
$c.Logon([ABB.Robotics.Controllers.UserInfo]::DefaultUser)
Log "Conectado a $($c.SystemName) ($($ci.IPAddress))  virtual=$($c.IsVirtual)"

$io = $c.IOSystem
$sSol = $io.GetSignal("VIS_SOLICITA"); $sOk = $io.GetSignal("VIS_OK")
$bits = @($io.GetSignal("VIS_B0"), $io.GetSignal("VIS_B1"), $io.GetSignal("CLS_B0"), $io.GetSignal("CLS_B1"))
if (-not $sSol -or -not $sOk -or ($bits -contains $null)) { Log "Faltan senales VIS_* en el controlador (cargar EIO_Abel_RW5_*.cfg)"; exit 1 }
$sOk.Value = 0

# ---------- servidor de vision (Python) ----------
$py = (Get-Command python -ErrorAction SilentlyContinue).Source
if (-not $py) { Log "No se encuentra python"; exit 1 }
$psi = New-Object Diagnostics.ProcessStartInfo
$psi.FileName = $py
$psi.WorkingDirectory = $aqui
$psi.Arguments = if ($Carpeta) { "`"$aqui\vision_servidor.py`" --carpeta `"$Carpeta`"" } else { "`"$aqui\vision_servidor.py`" --camara $Camara" }
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.CreateNoWindow = $true
$vis = [Diagnostics.Process]::Start($psi)
$listo = $vis.StandardOutput.ReadLine() | ConvertFrom-Json
if (-not $listo.listo) { Log "Vision no arranco: $($listo.error)"; exit 1 }
Log "Vision lista: $($listo.fuente)"
Log "Esperando VIS_SOLICITA de Abel...  (Ctrl+C para salir)"

$atendida = $false
try {
  while ($true) {
    $sol = [int]$sSol.Value
    if ($sol -eq 1 -and -not $atendida) {
      $vis.StandardInput.WriteLine("foto"); $vis.StandardInput.Flush()
      $r = $vis.StandardOutput.ReadLine() | ConvertFrom-Json
      $cod = [int]$r.codigo
      for ($b = 0; $b -lt 4; $b++) { $bits[$b].Value = (($cod -shr $b) -band 1) }
      Start-Sleep -Milliseconds 100            # bits estables antes del OK
      $sOk.Value = 1
      $atendida = $true
      Log ("Pieza: {0,-7} codigo {1,2}  (blancos {2}, tubos {3}, {4} ms) {5}" -f $r.pieza, $cod, $r.blancos, $r.tubos, $r.ms, $r.foto)
    }
    elseif ($sol -eq 0 -and $atendida) {
      $sOk.Value = 0
      $atendida = $false
    }
    Start-Sleep -Milliseconds 50
  }
}
finally {
  try { $sOk.Value = 0 } catch {}
  try { $vis.StandardInput.WriteLine("salir"); $vis.WaitForExit(3000) | Out-Null } catch {}
  try { if (-not $vis.HasExited) { $vis.Kill() } } catch {}
  try { $c.Logoff(); $c.Dispose() } catch {}
  Log "Puente detenido"
}
