@echo off
cd /d "%~dp0"
py rag.py
if errorlevel 1 (
  echo.
  echo Something went wrong. Check that Python is installed from python.org
  pause
  exit /b
)
start "" report.html
pause
