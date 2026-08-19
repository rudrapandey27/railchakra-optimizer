# SIH25022 — AI-Powered Precise Train Traffic Control & Throughput Maximizer

<div align="center">

![Demo Banner](docs/banner.png)

**A full-stack, real-time Decision Support System (DSS) for railway traffic controllers.**

[![FastAPI](https://img.shields.io/badge/FastAPI-0.140+-00d4ff?style=flat-square&logo=fastapi)](https://fastapi.tiangolo.com)
[![OR-Tools](https://img.shields.io/badge/OR--Tools-CP--SAT-7c3aed?style=flat-square)](https://developers.google.com/optimization)
[![React](https://img.shields.io/badge/React-18-61dafb?style=flat-square&logo=react)](https://react.dev)
[![SimPy](https://img.shields.io/badge/SimPy-4.x-ff6d00?style=flat-square)](https://simpy.readthedocs.io)
[![License](https://img.shields.io/badge/License-MIT-green?style=flat-square)](LICENSE)

</div>

---

## Overview

This system dynamically resolves block conflicts, automates train precedence and overtaking decisions, schedules crossing manoeuvres, and maximises line throughput — all while strictly enforcing Indian Railways safety headway constraints.

### Key Features

| Feature | Implementation |
|---|---|
| **Real-time simulation** | SimPy DES engine, 60× wall-clock speed, background thread |
| **MILP optimisation** | OR-Tools CP-SAT solver (≤500 ms) + EDF heuristic fallback |
| **Safety enforcement** | 4-rule interlocking shield — never bypassed, even in fallback |
| **WebSocket telemetry** | 2 Hz live SectionSnapshot stream to all connected dashboards |
| **5 conflict scenarios** | Bottleneck, cascade delay, peak hour, signal fault, baseline |
| **React dashboard** | Track SVG, KPI gauges, conflict alerts, timetable diff matrix |
| **Demo mode** | Animated mock data — dashboard works without backend |

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        Frontend (React + Vite)                   │
│                                                                   │
│  Tab 1: Live Monitor                                             │
│    ┌──────────────────────────────────────────────────────────┐  │
│    │  TrackVisualizer  ─── 50 km SVG with live train markers  │  │
│    ├────────────────┬──────────────────┬──────────────────────┤  │
│    │ ControllerPanel│ MetricsDashboard │ ConflictAlerts       │  │
│    └────────────────┴──────────────────┴──────────────────────┘  │
│                                                                   │
│  Tab 2: Timetable Diff  (Default vs AI Optimized plan matrix)    │
│  Tab 3: System Log      (Raw telemetry stream + JSON snapshot)   │
│                                                                   │
│  WebSocket /ws/telemetry  ◄──── 2 Hz ────────────────────────┐  │
└─────────────────────────────────────────────────────────────────│─┘
                                                                  │
┌─────────────────────────────────────────────────────────────────▼─┐
│                       Backend (FastAPI + SimPy)                    │
│                                                                     │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────────┐ │
│  │ Track Network │  │  Simulator   │  │      Optimizer Stack      │ │
│  │  (NetworkX)  │  │  (SimPy DES) │  │  ┌────────┐ ┌─────────┐  │ │
│  │  33 blocks   │  │  60× speed   │  │  │CP-SAT  │→│Heuristic│  │ │
│  │  4 stations  │  │  BG thread   │  │  │OR-Tools│ │  (EDF)  │  │ │
│  │  2 loops     │  │  2 Hz snap   │  │  └────────┘ └─────────┘  │ │
│  └──────────────┘  └──────────────┘  │     Safety Shield ↓       │ │
│                                      │  4-rule interlocking check │ │
│                                      └──────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────┘
```

### Track Layout (50 km corridor)

```
StationA ──[blk 0-4]── StationB ──[blk 5-9]── StationC ──[blk 10-14]── StationD
            (2 tracks)    └─Loop─┘  (2 tracks)    └─Loop─┘   (2 tracks)
```

- **33 main blocks** × 1.5 km each = 49.5 km
- **4 stations**: StationA (km 0), StationB (km 7.5), StationC (km 22.5), StationD (km 49.5)
- **2 crossing loops**: StationB_Loop (blk 5), StationC_Loop (blk 15)
- **Automatic block signalling** with red/yellow/green aspects

---

## Quick Start

### Prerequisites

- Python 3.11+
- Node.js 18+

### Option A — One-click (Windows)

```bat
double-click run.bat
```

### Option B — Manual

```bash
# Terminal 1 — Backend
cd rail-throughput-optimizer/backend
pip install -r requirements.txt
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload

# Terminal 2 — Frontend
cd rail-throughput-optimizer/frontend
npm install
node node_modules/vite/bin/vite.js
```

### Option C — Docker Compose

```bash
cd rail-throughput-optimizer
docker-compose up
```

### URLs

| Service | URL |
|---|---|
| 🚆 Dashboard | **http://localhost:5173** |
| 📖 API Docs (Swagger) | http://localhost:8000/docs |
| 🔌 WebSocket | ws://localhost:8000/ws/telemetry |
| ❤️ Health | http://localhost:8000/health |

> **Note**: The dashboard runs in **Demo Mode** automatically if the backend is unreachable — animated mock data is shown so the UI always works.

---

## API Reference

### REST Endpoints

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/` | Service info |
| `GET` | `/health` | System health + live counters |
| `GET` | `/api/scenarios` | List all 5 conflict scenarios |
| `POST` | `/api/scenario/load` | Inject a named scenario |
| `POST` | `/api/optimizer/run` | Trigger CP-SAT solve |
| `POST` | `/api/controller/action` | Accept / Reject AI recommendation |
| `GET` | `/api/metrics` | Current KPI metrics |
| `GET` | `/api/state` | Full SectionSnapshot (REST fallback) |

### WebSocket

```
ws://localhost:8000/ws/telemetry
```

Pushes `SectionSnapshot` JSON at 2 Hz:

```json
{
  "sim_time": 4200.0,
  "active_scenario": "bottleneck_freight_express",
  "solver_status": "optimal",
  "trains": [ { "train_id": "T1", "display_name": "20801", "speed_kmh": 148, ... } ],
  "blocks": [ { "block_index": 0, "status": "clear", ... } ],
  "signals": [ { "signal_id": "SIG_00", "aspect": "green", ... } ],
  "conflicts": [],
  "recommendation": null,
  "metrics": { "throughput_trains_per_hour": 4.2, "avg_delay_seconds": 210, ... }
}
```

---

## Conflict Scenarios

| ID | Description | Trains |
|---|---|---|
| `bottleneck_freight_express` | Freight blocking Vande Bharat — **default** | 4 |
| `cascading_delay` | Rajdhani 15 min late → 3 cascade delays | 4 |
| `peak_hour` | 8 trains in 50 km simultaneously | 8 |
| `signal_fault` | Emergency hold — block 17 signal failure | 4 |
| `normal_operations` | Baseline 3-train ops | 3 |

---

## Train Categories & Priorities

| Category | Priority Weight | Max Speed |
|---|---|---|
| Vande Bharat | 10 | 160 km/h |
| Rajdhani | 10 | 130 km/h |
| Express | 5 | 110 km/h |
| Passenger | 3 | 90 km/h |
| Freight | 1 | 60 km/h |

---

## Safety Rules (always enforced)

1. **Single Occupancy** — Only one train per 1.5 km block at any time
2. **Headway ≥ 3 min** — Minimum 180 s gap between same-direction trains
3. **Block Gap ≥ 2** — At least 2 clear blocks between consecutive trains
4. **No Head-on** — Opposing movements on the same single-track section forbidden

---

## Optimisation Objective

The CP-SAT solver minimises:

$$\min \sum_{i} W_i \cdot d_i \;+\; \alpha \sum_{i} s_i$$

Where:
- $W_i$ = priority weight of train $i$
- $d_i$ = delay in seconds for train $i$
- $s_i$ = number of stops imposed
- $\alpha$ = 3.0 (stop penalty coefficient)

Timeout: **500 ms** → automatic fallback to EDF heuristic (< 10 ms).

---

## Project Structure

```
rail-throughput-optimizer/
├── backend/
│   ├── app/
│   │   ├── config.py                 # Constants (33 blocks, 1.5 km, headway rules)
│   │   ├── main.py                   # FastAPI + WebSocket broadcaster
│   │   ├── models/
│   │   │   ├── track_network.py      # NetworkX directed graph
│   │   │   ├── train.py              # TrainState Pydantic models
│   │   │   └── telemetry.py          # SectionSnapshot schema
│   │   ├── optimizer/
│   │   │   ├── milp_solver.py        # OR-Tools CP-SAT
│   │   │   ├── safety_shield.py      # Interlocking rules
│   │   │   └── heuristics.py        # EDF + loop-diversion fallback
│   │   ├── simulation/
│   │   │   ├── simulator.py          # SimPy DES engine
│   │   │   └── scenario_generator.py # 5 pre-built scenarios
│   │   └── api/routes.py             # REST route handlers
│   ├── requirements.txt
│   └── Dockerfile
├── frontend/
│   └── src/
│       ├── components/
│       │   ├── TrackVisualizer.jsx   # Live SVG schematic
│       │   ├── ControllerPanel.jsx   # Scenario + optimizer controls
│       │   ├── MetricsDashboard.jsx  # KPI cards, gauges, sparklines
│       │   ├── ConflictAlerts.jsx    # Real-time alert feed
│       │   └── TimetableComparison.jsx # Default vs AI diff matrix
│       ├── hooks/
│       │   ├── useWebSocket.js       # Auto-reconnecting WS + mock fallback
│       │   └── mockData.js           # Animated demo data generator
│       └── App.jsx                   # Tabbed root layout
├── docker-compose.yml
├── run.bat                           # Windows one-click launcher
├── run.sh                            # Unix/macOS launcher
└── README.md
```

---

## Development

### Backend hot-reload
```bash
cd backend
uvicorn app.main:app --reload
```

### Frontend hot-reload
```bash
cd frontend
node node_modules/vite/bin/vite.js
```

### Run backend tests
```bash
cd backend
python test_backend.py
```

---

## License

MIT © SIH25022 Team
