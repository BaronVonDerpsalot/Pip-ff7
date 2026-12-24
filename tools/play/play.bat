@echo off
rem Gets the latest main and opens the game on one graphics driver: play.bat vulkan, or play.bat d3d12.
rem The double-click launchers next to the repo call it. See docs\recipes\renderer.md.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\review\review.ps1" -Driver %1
if errorlevel 1 pause
