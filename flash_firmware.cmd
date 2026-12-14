@echo off
setlocal enabledelayedexpansion
title ECG Software - ESP32 Firmware Flasher

:: Locate firmware directory
set "SCRIPT_DIR=%~dp0"
if exist "%SCRIPT_DIR%firmware\platformio.ini" (
    set "FIRMWARE_DIR=%SCRIPT_DIR%firmware"
    set "ROOT_DIR=%SCRIPT_DIR%"
) else (
    set "FIRMWARE_DIR=%SCRIPT_DIR%"
    set "ROOT_DIR=%SCRIPT_DIR%..\"
)

cd /d "%FIRMWARE_DIR%"

:RESOLVE_PIO
set "PIO_CMD="
if exist "%USERPROFILE%\.platformio\penv\Scripts\pio.exe" set "PIO_CMD="%USERPROFILE%\.platformio\penv\Scripts\pio.exe""
if not defined PIO_CMD where pio >nul 2>&1 && set "PIO_CMD=pio"
if not defined PIO_CMD if exist "%ROOT_DIR%env\Scripts\pio.exe" set "PIO_CMD="%ROOT_DIR%env\Scripts\pio.exe""
if not defined PIO_CMD (
    py -3.12 -m platformio --version >nul 2>&1 && set "PIO_CMD=py -3.12 -m platformio"
)
if not defined PIO_CMD (
    py -3 -m platformio --version >nul 2>&1 && set "PIO_CMD=py -3 -m platformio"
)
if not defined PIO_CMD (
    python -m platformio --version >nul 2>&1 && set "PIO_CMD=python -m platformio"
)

:MENU
cls
echo ================================================================
echo   ECG Software - ESP32 Firmware Management
echo ================================================================
echo.
if defined PIO_CMD (
    echo   PlatformIO Status: [INSTALLED]
) else (
    echo   PlatformIO Status: [NOT FOUND - Press 1 to install]
)
echo.
echo   [1] Install / Verify PlatformIO
echo   [2] Check Connected Devices (COM Ports)
echo   [3] Flash Firmware to ESP32
echo   [4] Full Run (Verify PlatformIO -^> Detect Device -^> Flash)
echo   [0] Exit
echo.
echo ================================================================
choice /c 12340 /m "Select option"

if errorlevel 5 goto :MENU_EXIT
if errorlevel 4 goto :MENU_AUTO
if errorlevel 3 goto :MENU_FLASH
if errorlevel 2 goto :MENU_CHECK
if errorlevel 1 goto :MENU_INSTALL
goto :MENU

:: ------------------------------------------------------------------
:: Option 1: Install / Verify PlatformIO
:: ------------------------------------------------------------------
:MENU_INSTALL
cls
call :DO_INSTALL
echo.
echo Press any key to return to menu...
pause >nul
goto :RESOLVE_PIO

:DO_INSTALL
echo ================================================================
echo   Step 1: Install / Verify PlatformIO
echo ================================================================
if defined PIO_CMD (
    echo [*] PlatformIO is already installed:
    call %PIO_CMD% --version
    echo [OK] PlatformIO Core is ready.
    exit /b 0
)

echo [*] PlatformIO was not found. Installing via pip...

set "PIP_CMD="
if exist "%ROOT_DIR%env\Scripts\pip.exe" set "PIP_CMD="%ROOT_DIR%env\Scripts\pip.exe""
if not defined PIP_CMD where pip >nul 2>&1 && set "PIP_CMD=pip"
if not defined PIP_CMD set "PIP_CMD=py -3 -m pip"

echo [*] Using pip command: %PIP_CMD%
call %PIP_CMD% install platformio

:: Re-check installation
if exist "%USERPROFILE%\.platformio\penv\Scripts\pio.exe" (
    set "PIO_CMD="%USERPROFILE%\.platformio\penv\Scripts\pio.exe""
) else if exist "%ROOT_DIR%env\Scripts\pio.exe" (
    set "PIO_CMD="%ROOT_DIR%env\Scripts\pio.exe""
) else (
    where pio >nul 2>&1 && set "PIO_CMD=pio"
)
if not defined PIO_CMD set "PIO_CMD=python -m platformio"

echo.
call %PIO_CMD% --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] PlatformIO installation could not be completed.
    echo Please verify Python and pip are installed and connected to internet.
    exit /b 1
) else (
    echo [SUCCESS] PlatformIO Core installed successfully!
    call %PIO_CMD% --version
    exit /b 0
)

:: ------------------------------------------------------------------
:: Option 2: Check Connected Devices
:: ------------------------------------------------------------------
:MENU_CHECK
cls
call :DO_CHECK
echo.
echo Press any key to return to menu...
pause >nul
goto :MENU

:DO_CHECK
echo ================================================================
echo   Step 2: Check Connected Devices (COM Ports)
echo ================================================================
if not defined PIO_CMD call :DO_INSTALL
if not defined PIO_CMD exit /b 1

echo [*] Scanning for connected USB serial ports...
echo.
call %PIO_CMD% device list
echo.
echo ----------------------------------------------------------------
echo   Troubleshooting if ESP32 is not listed:
echo   1. Ensure the ESP32 is securely connected via USB.
echo   2. Verify your USB cable supports DATA (some cables are charge-only).
echo   3. Install CP210x or CH340 USB drivers if Windows does not recognize it.
echo ----------------------------------------------------------------
exit /b 0

:: ------------------------------------------------------------------
:: Option 3: Flash Firmware
:: ------------------------------------------------------------------
:MENU_FLASH
cls
call :DO_FLASH
echo.
echo Press any key to return to menu...
pause >nul
goto :MENU

:DO_FLASH
echo ================================================================
echo   Step 3: Build & Flash Firmware to ESP32
echo ================================================================
if not defined PIO_CMD call :DO_INSTALL
if not defined PIO_CMD exit /b 1

echo [*] Target configuration: esp32dev (board), arduino (framework)
echo [*] Compiling firmware and uploading to ESP32...
echo.
call %PIO_CMD% run --target upload

if errorlevel 1 (
    echo.
    echo ================================================================
    echo [ERROR] Firmware upload failed.
    echo.
    echo Common fixes:
    echo   1. Hold down the "BOOT" button on the ESP32 board while upload begins.
    echo   2. Close ECG Software or any Serial Monitor using the COM port.
    echo   3. Disconnect and reconnect the USB cable, then re-check device.
    echo ================================================================
    exit /b 1
) else (
    echo.
    echo ================================================================
    echo [SUCCESS] Firmware compiled and uploaded successfully!
    echo ESP32 is now flashed and running the ECG acquisition firmware.
    echo ================================================================
    exit /b 0
)

:: ------------------------------------------------------------------
:: Option 4: Full Automated Sequence
:: ------------------------------------------------------------------
:MENU_AUTO
cls
echo ================================================================
echo   Step 1 of 3: Verifying PlatformIO...
echo ================================================================
call :DO_INSTALL
if errorlevel 1 (
    echo [ERROR] Cannot proceed without PlatformIO.
    pause
    goto :MENU
)

echo.
echo ================================================================
echo   Step 2 of 3: Checking Connected Devices...
echo ================================================================
call :DO_CHECK

echo.
choice /c YN /m "Proceed with flashing now?"
if errorlevel 2 goto :MENU

echo.
echo ================================================================
echo   Step 3 of 3: Flashing Firmware...
echo ================================================================
call :DO_FLASH
echo.
echo Press any key to return to menu...
pause >nul
goto :MENU

:MENU_EXIT
endlocal
exit /b 0
