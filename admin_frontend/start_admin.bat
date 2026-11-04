@echo off
title TrueFile Police Admin Portal
echo ===================================================
echo   TrueFile Police Command Center (Admin Web)
echo ===================================================
echo Starting Vite Dev Server on http://localhost:3000...
echo.
cd /d "%~dp0"
call npm run dev
pause

