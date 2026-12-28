@echo off
cd /d "%~dp0"
set "GODOT=C:\Users\nahuel\Desktop\Instaladores y comprimidos\Herramientas portatiles\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
"%GODOT%" --headless --path . --import
"%GODOT%" --headless --path . --fixed-fps 60 -s test_explorar.gd
"%GODOT%" --headless --path . --fixed-fps 60 -s test_tiempo.gd
"%GODOT%" --headless --path . --fixed-fps 60 -s test_vuelta.gd
if not defined NOPAUSE pause
