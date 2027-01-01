# Household Expense Tracker

A cross-platform **Household Allowance and Expense Tracker** built with **Flutter** (Windows Desktop & Android) and a **self-hosted FastAPI + SQLite** sync backend. Designed for offline-first local storage with seamless multi-device syncing over your LAN or Tailscale.

## Features
- **Cross-Platform App:** Responsive UI supporting both Windows desktop and Android.
- **Offline-First Storage:** Local SQLite persistence powered by Drift and Riverpod state management.
- **Multi-Device Sync:** Sync expenses and allowances across devices via a lightweight FastAPI backend (Docker-ready).
- **Analytics & Reports:** Visual spending charts (`fl_chart`) and CSV/PDF export support.
- **Privacy & Security:** Optional 4-digit PIN lock and full local data control.

## Tech Stack
- **Frontend:** Flutter, Dart, Riverpod, Drift (SQLite), `fl_chart`
- **Backend:** Python, FastAPI, Uvicorn, SQLite, Docker

## Getting Started

### 1. Run the Backend
```bash
cd backend
# Without Docker:
.\.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000

# Or with Docker:
docker compose up -d --build
