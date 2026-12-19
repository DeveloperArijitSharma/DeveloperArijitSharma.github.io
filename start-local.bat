@echo off
setlocal
cd /d "%~dp0"
where python >nul 2>nul
if errorlevel 1 (
  echo Python was not found. Install Python 3 or start a local static server another way.
  pause
  exit /b 1
)
start "Lodha Inspiro Web Server" cmd /k "cd /d ""%~dp0"" && python -m http.server 5173"
timeout /t 2 /nobreak >nul
start "" http://localhost:5173
endlocal
