@echo off
rem Branch picker: double-click this file. Lists the repo's branches, you pick one, and it loads it safely
rem (your uncommitted changes are stashed and put back, never thrown away). How-to: docs\recipes\branch-picker.md
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0pick-branch.ps1"
echo.
pause
