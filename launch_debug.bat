@echo off
setlocal
set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"

start "Portal 2 Roguelite - Debug Terminal" powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%\debug_terminal.ps1" -ModDir "%SCRIPT_DIR%"
call "%SCRIPT_DIR%\launch.bat"
