@echo off
rem Send Christine an update: double-click this file. It makes the update from this checkout, plays her game with it,
rem then shows what it is and asks before anything is sent. Nothing goes out unless you type SEND.
rem How-to: docs\recipes\updates.md.
setlocal
cd /d "%~dp0..\.."
python tools\build\update.py patch || goto failed
echo.
python tools\build\update.py send || goto failed
pause
exit /b 0

:failed
echo.
echo Not sent. Read the lines above.
pause
exit /b 1
