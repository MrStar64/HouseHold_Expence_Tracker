import os
from pathlib import Path


def get_db_path() -> Path:
    """Return the SQLite database file path from DB_PATH env var or local default."""
    raw = os.getenv("DB_PATH", str(Path(__file__).resolve().parent.parent / "data" / "spending_tracker.db"))
    path = Path(raw)
    path.parent.mkdir(parents=True, exist_ok=True)
    return path
