@echo off
setlocal
cd /d "%~dp0"
title ECG Software Environment Setup

:: 1. If virtual environment exists, run setup_env.py with it
if exist "env\Scripts\python.exe" (
    "env\Scripts\python.exe" "app\setup_env.py" %*
    if not errorlevel 1 goto :END
)

:: 2. Fallback to Python Launcher (py) or system python
py -3 "app\setup_env.py" %* 2>nul
if not errorlevel 1 goto :END

python "app\setup_env.py" %*
if not errorlevel 1 goto :END

:: 3. Error reporting (keeps console open on error)
echo.
echo ================================================================
echo [ERROR] Failed to run setup_env.py.
echo Please ensure Python 3.10+ is installed from https://python.org
echo and added to PATH.
echo ================================================================
pause

:END
endlocal
