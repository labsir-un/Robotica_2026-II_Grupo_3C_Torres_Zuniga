@echo off
rem Puente camara (C920, indice 1) <-> robot real IRC5_ABEL.
rem Para la simulacion:  Iniciar_puente_vision.bat Abel_RW515
set CTRL=%1
if "%CTRL%"=="" set CTRL=IRC5_ABEL
cd /d "%~dp0"
"%windir%\SysWOW64\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0puente_vision.ps1" -Controlador %CTRL% -Camara 1
pause
