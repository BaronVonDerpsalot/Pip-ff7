@echo off
rem Double-click: gets the latest main and opens the game on the review list. See docs\recipes\review-list.md.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0review.ps1"
if errorlevel 1 pause
