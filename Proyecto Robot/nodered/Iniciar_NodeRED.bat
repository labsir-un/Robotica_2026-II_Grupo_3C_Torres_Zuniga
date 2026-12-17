@echo off
title node-red
echo Iniciando Node-RED... (NO cerrar esta ventana mientras uses el dashboard)
echo Dashboard: http://127.0.0.1:1880/ui
echo.
start "" /b cmd /c "timeout /t 8 >nul & start http://127.0.0.1:1880/ui"
"C:\Program Files\nodejs\node.exe" "%APPDATA%\npm\node_modules\node-red\red.js"
pause
