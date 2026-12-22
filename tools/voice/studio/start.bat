@echo off
cd /d "%~dp0"
where py >nul 2>nul && (py studio.py) || (python studio.py)
pause
