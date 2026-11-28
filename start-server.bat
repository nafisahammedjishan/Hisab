@echo off
chcp 65001 >nul
title Hishab - Personal Expense Tracker
cd /d "%~dp0"
where python >nul 2>&1
if errorlevel 1 (
  echo Python is not installed. Get it from https://www.python.org/downloads/ ^(tick "Add to PATH"^).
  pause
  exit /b 1
)
netstat -ano | findstr /R /C:":8080 .*LISTENING" >nul 2>&1
if %errorlevel% equ 0 (
  echo Hishab is already running.
  start "" http://localhost:8080
  exit /b 0
)
start "" /min cmd /c "timeout /t 2 /nobreak >nul & start "" http://localhost:8080"
python server.py
pause
