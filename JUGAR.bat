@echo off
cd /d "%~dp0"
start "" http://localhost:8937
node servidor.js
pause
