@echo off
title Hishab (হিসাব) — Production SQLite Server & Web App
echo =================================================================
echo   Hishab (হিসাব) — Smart Student Expense Tracker & Financial OS
echo   SQLite 3 Backend Database & Production Web Application
echo =================================================================
echo.
echo Checking database server status on port 8080...

netstat -ano | findstr :8080 >nul 2>&1
if %errorlevel% equ 0 (
    echo [OK] Backend server and SQLite database (hishab.db) is already running!
) else (
    echo [INFO] Starting Hishab backend server...
    start /b python server.py
    timeout /t 2 /nobreak >nul
)

echo.
echo Local PC URL:      http://localhost:8080
echo Mobile / iPhone:   http://192.168.0.157:8080
echo Database File:     %~dp0data\hishab.db
echo.
echo Opening Hishab in default browser...
start http://localhost:8080
exit
