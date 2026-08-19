#!/bin/bash
# ────────────────────────────────────────────────────────────────────
#  SIH25022 — Rail Throughput Optimizer  |  Local Dev Launcher (Unix)
# ────────────────────────────────────────────────────────────────────
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo ""
echo "  🚆 SIH25022 — AI Rail Traffic Controller"
echo "  ───────────────────────────────────────────"
echo ""

# ── Backend ──────────────────────────────────────────────────────────
echo "[1/3] Installing Python backend dependencies..."
cd "$SCRIPT_DIR/backend"
pip install -r requirements.txt -q

echo "[2/3] Starting FastAPI backend on http://localhost:8000 ..."
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload &
BACKEND_PID=$!

# Wait for backend
sleep 2

# ── Frontend ─────────────────────────────────────────────────────────
echo "[3/3] Installing frontend dependencies and starting Vite..."
cd "$SCRIPT_DIR/frontend"
npm install --silent
npm run dev &
FRONTEND_PID=$!

echo ""
echo "  ✓ Backend  → http://localhost:8000"
echo "  ✓ API Docs → http://localhost:8000/docs"
echo "  ✓ Frontend → http://localhost:5173"
echo ""
echo "  Press Ctrl+C to stop all services."

trap "kill $BACKEND_PID $FRONTEND_PID 2>/dev/null; exit 0" INT TERM
wait
