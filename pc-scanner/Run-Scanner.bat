@echo off
:: PC Health Scanner launcher - right-click and "Run as administrator" for the full scan
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0PCScanner.ps1"
pause
