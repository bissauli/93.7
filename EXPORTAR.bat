@echo off
cd /d "%~dp0"
set "GODOT=C:\Users\nahuel\Desktop\Instaladores y comprimidos\Herramientas portatiles\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
"%GODOT%" --headless --path . --export-release Web build/index.html
for %%f in (web\manifest.json luna\letra.ttf icono.png docs\title.webp) do copy /y %%f build\ >nul
if not exist build\windows mkdir build\windows
"%GODOT%" --headless --path . --export-release Windows "build/windows/A whisper and a sigh.exe"
copy /y "build\windows\A whisper and a sigh.exe" "%USERPROFILE%\Desktop\A whisper and a sigh.exe" || (echo No se pudo copiar al escritorio: cerra el juego y volve a exportar. & if not defined NOPAUSE pause
exit /b 1)
if not defined NOPAUSE pause
