@echo off
rem Doble clic: apaga la demo local completa.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0demo-apagar.ps1"
pause
