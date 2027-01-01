# Household Expense Tracker Rules

## Stack & Architecture
- Frontend: Flutter (Material 3) targeting both Android `.apk` and Windows `.exe` from a single codebase.
- State Management: Riverpod.
- Local DB: Drift (SQLite) for 100% offline-first usage on Android and Windows.
- Backend Sync Server: Minimal Python FastAPI + SQLite inside `backend/` with `Dockerfile` and `docker-compose.yml`.

## Domain Rules
- Currency: Strictly Indian Rupees (`₹`, e.g., `₹1,250`) formatted via `intl`.
- Core Data Model:
  - `cycles`: `id` (UUID), `title`, `amount_received`, `start_date`, `end_date` (nullable), `status` (`active` / `closed`), `rolled_over_from` (nullable), `updated_at`, `is_deleted`, `sync_status`.
  - `expenses`: `id` (UUID), `cycle_id`, `item_name`, `amount`, `category`, `date`, `note`, `updated_at`, `is_deleted`, `sync_status`.
- Categories: Groceries, Vegetables/Fruits, Dairy, Utilities/Bills, Medicines, Transport, Household Supplies, Other.
- Sync Protocol: Last-write-wins using `updated_at` timestamps via `POST /sync/push` and `GET /sync/pull?since=<timestamp>`. Server URL is configurable in Settings (for LAN or Tailscale IP).

## Verification
- After backend edits, run `pytest` (if tests exist) or verify FastAPI imports cleanly.
- After Flutter edits, run `flutter analyze` and fix any warnings/errors before finishing.
