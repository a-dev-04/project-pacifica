@echo off
setlocal enabledelayedexpansion

set "SCRIPT_DIR=%~dp0"
if not defined ASAR_BIN set "ASAR_BIN=asar"

if "%~1"=="" (
    echo Usage: %~nx0 ^<path_to_DKC3_USA.sfc^> [output_rom.sfc]
    exit /b 1
)

set "INPUT_ROM=%~1"
if "%~2"=="" (
    set "OUTPUT_ROM=%SCRIPT_DIR%Project_Pacifica_Alpha.sfc"
) else (
    set "OUTPUT_ROM=%~2"
)

if not exist "%INPUT_ROM%" (
    echo Error: Input ROM not found: %INPUT_ROM%
    exit /b 1
)

where python3 >nul 2>nul
if errorlevel 1 (
    where python >nul 2>nul
    if errorlevel 1 (
        echo Error: Python 3 is required.
        exit /b 1
    )
    set "PY_BIN=python"
) else (
    set "PY_BIN=python3"
)

set "TEMP_MAINMAP_PATH=%SCRIPT_DIR%assets\Pacifica_MainMapPath.bin"

echo 1/3 Generating Main Map path tiles from your clean DKC3 (USA) ROM...
%PY_BIN% "%SCRIPT_DIR%scripts\generate_mainmap_path.py" "%INPUT_ROM%" "%TEMP_MAINMAP_PATH%"
if errorlevel 1 goto :fail

echo 2/3 Copying base ROM to %OUTPUT_ROM%...
copy /y "%INPUT_ROM%" "%OUTPUT_ROM%" >nul
if errorlevel 1 goto :fail

echo 3/3 Applying Project: Pacifica patch with Asar...
"%ASAR_BIN%" --fix-checksum=on "%SCRIPT_DIR%patch\build.asm" "%OUTPUT_ROM%"
if errorlevel 1 goto :fail

if exist "%TEMP_MAINMAP_PATH%" del /q "%TEMP_MAINMAP_PATH%"
echo.
echo Success! Built: %OUTPUT_ROM%
exit /b 0

:fail
if exist "%TEMP_MAINMAP_PATH%" del /q "%TEMP_MAINMAP_PATH%"
exit /b 1
