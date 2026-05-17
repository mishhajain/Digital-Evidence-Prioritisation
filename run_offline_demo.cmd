@echo off
setlocal

if "%~1"=="" (
    powershell -ExecutionPolicy Bypass -File "%~dp0run_offline_demo.ps1" -Interactive
    set "CODE=%ERRORLEVEL%"
    echo.
    pause
    exit /b %CODE%
)

powershell -ExecutionPolicy Bypass -File "%~dp0run_offline_demo.ps1" %*
exit /b %ERRORLEVEL%
