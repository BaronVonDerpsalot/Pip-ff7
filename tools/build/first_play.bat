@echo off
rem The first play of Tidesend (docs/recipes/release.md): double-click. Makes ..\builds\first-play\Pip First Play.exe.
setlocal
cd /d "%~dp0..\.."
if not defined GODOT for %%F in ("C:\Games\Godot\Godot_v4.7*_win64_console.exe") do set "GODOT=%%~fF"
if not defined GODOT goto failed
if not exist "..\builds\first-play" mkdir "..\builds\first-play"
python tools\build\set_regions.py || goto failed
"%GODOT%" --headless --path . --import || goto failed
"%GODOT%" --headless --path . --export-release "Windows First Play" "../builds/first-play/Pip First Play.exe" || goto failed
if not exist "..\builds\first-play\Pip First Play.exe" goto failed
echo. & echo Done: ..\builds\first-play\Pip First Play.exe
start "" explorer "..\builds\first-play"
pause
exit /b 0
:failed
echo. & echo BUILD FAILED. Read the lines above.
pause
exit /b 1
