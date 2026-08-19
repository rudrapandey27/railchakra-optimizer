@echo off
REM ──────────────────────────────────────────────────────────────────────────
REM  SIH25022 — AI Rail Traffic Controller  |  Windows Dev Launcher
REM  Starts: FastAPI backend (:8000)  +  Vite frontend (:5173)
REM ──────────────────────────────────────────────────────────────────────────
setlocal EnableDelayedExpansion

echo.
echo   ┌──────────────────────────────────────────────────────────┐
echo   │   SIH25022 — AI-Powered Train Traffic Control DSS        │
echo   │   FastAPI + SimPy + OR-Tools  /  React + Vite            │
echo   └──────────────────────────────────────────────────────────┘
echo.

set "ROOT=%~dp0"
set "BACKEND=%ROOT%backend"
set "FRONTEND=%ROOT%frontend"

REM ── Check Python ──────────────────────────────────────────────────────────
where python >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Python not found. Please install Python 3.11+ and add to PATH.
    pause & exit /b 1
)

REM ── Check Node.js ─────────────────────────────────────────────────────────
where node >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Node.js not found. Please install Node.js 18+ and add to PATH.
    pause & exit /b 1
)

REM ── Install Python deps ───────────────────────────────────────────────────
echo [1/4] Checking Python backend dependencies...
cd /d "%BACKEND%"
python -m pip install -r requirements.txt -q
if %ERRORLEVEL% NEQ 0 (
    echo [WARN] pip install encountered issues. Continuing anyway...
)
echo       Done.

REM ── Install Node deps ─────────────────────────────────────────────────────
echo [2/4] Checking frontend npm dependencies...
cd /d "%FRONTEND%"
if not exist "node_modules" (
    echo       Installing npm packages ^(first run^)...
    call npm install --silent
)
echo       Done.

REM ── Start Backend ─────────────────────────────────────────────────────────
echo [3/4] Starting FastAPI backend on http://localhost:8000 ...
start "Rail-Backend [FastAPI:8000]" cmd /k ^
  "cd /d ""%BACKEND%"" && python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload"

REM Wait for backend to boot
timeout /t 4 /nobreak > nul

REM ── Start Frontend ────────────────────────────────────────────────────────
echo [4/4] Starting Vite frontend on http://localhost:5173 ...
start "Rail-Frontend [Vite:5173]" cmd /k ^
  "cd /d ""%FRONTEND%"" && node node_modules/vite/bin/vite.js"

REM ── Done ──────────────────────────────────────────────────────────────────
echo.
echo   ✓  Backend  → http://localhost:8000
echo   ✓  API Docs → http://localhost:8000/docs
echo   ✓  Frontend → http://localhost:5173
echo.
echo   Both servers are running in separate windows.
echo   Press any key to open the dashboard in your browser...
echo.
pause > nul
start "" "http://localhost:5173"
