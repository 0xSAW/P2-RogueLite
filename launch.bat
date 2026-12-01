@echo off
setlocal EnableDelayedExpansion

set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"
set "PATH_FILE=%SCRIPT_DIR%\local_portal2_path.txt"
set "PORTAL2_DIR="

:: 1. Load saved local path if valid
if exist "%PATH_FILE%" (
    set /p PORTAL2_DIR=<"%PATH_FILE%"
    if not exist "!PORTAL2_DIR!\portal2.exe" set "PORTAL2_DIR="
)

:: 2. Try auto-detecting via Steam Registry + libraryfolders.vdf
if not defined PORTAL2_DIR (
    for /f "usebackq delims=" %%P in (`powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%\find_portal2.ps1"`) do (
        set "PORTAL2_DIR=%%P"
    )
)

:: 3. Prompt user if still not found
:prompt_path
if not defined PORTAL2_DIR (
    echo.
    echo Could not auto-detect your Steam Portal 2 folder.
    set /p "PORTAL2_DIR=Enter the full path to your Portal 2 folder (containing portal2.exe): "
    set "PORTAL2_DIR=!PORTAL2_DIR:"=!"
)

if not exist "!PORTAL2_DIR!\portal2.exe" (
    echo [Error] portal2.exe not found in "!PORTAL2_DIR!". Please try again.
    set "PORTAL2_DIR="
    goto prompt_path
)

if not exist "!PORTAL2_DIR!\portal2\pak01_dir.vpk" (
    echo [Error] Portal 2 assets ^(portal2\pak01_dir.vpk^) not found in "!PORTAL2_DIR!".
    set "PORTAL2_DIR="
    goto prompt_path
)

:: Save locally (gitignored) for next launch
>"%PATH_FILE%" echo !PORTAL2_DIR!

:: Clear previous session console.log so debug logs stay clean
if exist "%SCRIPT_DIR%\console.log" del /q "%SCRIPT_DIR%\console.log"

:: Pack mod VPK and configure hardware-appropriate video.txt if missing
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%\prepare_env.ps1" -Portal2Dir "!PORTAL2_DIR!" -ModDir "%SCRIPT_DIR%"

echo Launching Portal 2 Roguelite using "!PORTAL2_DIR!"...
start "" /D "!PORTAL2_DIR!" "!PORTAL2_DIR!\portal2.exe" -game "%SCRIPT_DIR%" -novid -condebug -dev -nochapterprogress
if errorlevel 1 (
    echo [Error] Failed to start portal2.exe.
    pause
)
