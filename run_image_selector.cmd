@echo off
setlocal
powershell -ExecutionPolicy Bypass -File "%~dp0run_image_selector.ps1" %*
exit /b %ERRORLEVEL%
