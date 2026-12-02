@echo off
rem Opens the Zelda TotK player launcher in English (same lancador.ps1 as "Jogar Zelda.bat").
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0lancador.ps1" -Idioma en %*
