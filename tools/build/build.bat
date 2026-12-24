@echo off
rem One-click build: double-click this file. It exports the Web and Windows builds into ..\builds (next to
rem the repo, outside git), zips them for itch.io, and opens the folder. How-to: docs\recipes\delivery.md,
rem "One-click builds". Uses Godot from the GODOT variable if set, else the newest 4.7 console exe in
rem C:\Games\Godot\.
setlocal
cd /d "%~dp0..\.."
if not defined GODOT for %%F in ("C:\Games\Godot\Godot_v4.7*_win64_console.exe") do set "GODOT=%%~fF"
if not defined GODOT goto nogodot
if not exist "%GODOT%" goto nogodot
echo Using %GODOT%
if not exist "..\builds\web\site" mkdir "..\builds\web\site"
if not exist "..\builds\windows" mkdir "..\builds\windows"
if not exist "..\builds\windows-gift" mkdir "..\builds\windows-gift"

echo. & echo === Regions from release.json ===
python tools\build\set_regions.py || goto failed
python tools\build\update.py stamp || goto failed
echo. & echo === Importing ===
"%GODOT%" --headless --path . --import || goto failed
echo. & echo === Web build ===
"%GODOT%" --headless --path . --export-release "Web" ../builds/web/site/index.html || goto failed
echo. & echo === Windows build ===
"%GODOT%" --headless --path . --export-release "Windows Desktop" "../builds/windows/Pip FF7.exe" || goto failed
echo. & echo === Christine's copy (no debug keys) ===
"%GODOT%" --headless --path . --export-release "Windows Gift" "../builds/windows-gift/Pip FF7.exe" || goto failed
if not exist "..\builds\web\site\index.pck" goto failed
if not exist "..\builds\windows\Pip FF7.exe" goto failed
if not exist "..\builds\windows-gift\Pip FF7.exe" goto failed
python tools\build\update.py keep "..\builds\windows-gift\Pip FF7.exe" || goto failed
echo. & echo === The private film ===
python tools\build\private_film.py
echo. & echo === Is every file in it? ===
python tools\build\check_build.py "..\builds\windows\Pip FF7.exe" --list || goto failed
python tools\build\check_build.py "..\builds\windows-gift\Pip FF7.exe" --list || goto failed

echo. & echo === Zipping ===
powershell -NoProfile -Command "Compress-Archive -Path '..\builds\web\site\*' -DestinationPath '..\builds\web\pip-ff7-web.zip' -Force" || goto failed
powershell -NoProfile -Command "Compress-Archive -LiteralPath '..\builds\windows\Pip FF7.exe' -DestinationPath '..\builds\windows\pip-ff7-windows.zip' -Force" || goto failed

echo. & echo Done: ..\builds\web\pip-ff7-web.zip and ..\builds\windows\pip-ff7-windows.zip
start "" explorer "..\builds"
pause
exit /b 0

:nogodot
echo Godot 4.7 console exe not found. Put it in C:\Games\Godot\, or set GODOT to its full path first:
echo   set GODOT=D:\wherever\Godot_v4.7.2-stable_win64_console.exe
pause
exit /b 1

:failed
echo. & echo BUILD FAILED. Read the lines above. Export templates missing? See docs\recipes\delivery.md, "Once per PC".
pause
exit /b 1
