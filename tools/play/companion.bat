@echo off
rem Gets the latest main and opens the game with the phone companion on. See docs\recipes\companion.md.
set PIP_COMPANION=1
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\review\review.ps1"
if errorlevel 1 pause
