@echo off
cd /d "%~dp0"
set "GODOT=C:\Users\nahuel\Desktop\Instaladores y comprimidos\Herramientas portatiles\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
"%GODOT%" --headless --path . --export-release Web build/index.html
if not defined NOPAUSE pause
