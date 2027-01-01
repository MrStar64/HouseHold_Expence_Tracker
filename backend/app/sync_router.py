from datetime import datetime
import sqlite3
from typing import Any

from fastapi import APIRouter, HTTPException, Query

from .database import db_session, to_utc_iso, utc_now_iso
from .schemas import (
    CycleRecord,
    ExpenseRecord,
    SyncPullResponse,
    SyncPushRequest,
    SyncPushResponse,
)

router = APIRouter(prefix="/sync", tags=["sync"])


def _upsert_cycle(conn: sqlite3.Connection, cycle: CycleRecord) -> bool:
    """Apply LWW upsert for a cycle. Returns True if server state matches/accepted."""
    incoming_updated = to_utc_iso(cycle.updated_at)
    row = conn.execute(
        "SELECT updated_at FROM cycles WHERE id = ?",
        (cycle.id,),
    ).fetchone()

    params = (
        cycle.title,
        cycle.amount_received,
        to_utc_iso(cycle.start_date),
        to_utc_iso(cycle.end_date) if cycle.end_date else None,
        cycle.status,
        cycle.rolled_over_from,
        incoming_updated,
        1 if cycle.is_deleted else 0,
    )

    if row is None:
        conn.execute(
            """
            INSERT INTO cycles (
                id, title, amount_received, start_date, end_date,
                status, rolled_over_from, updated_at, is_deleted
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (cycle.id, *params),
        )
        return True

    if incoming_updated > row["updated_at"]:
        conn.execute(
            """
            UPDATE cycles SET
                title = ?, amount_received = ?, start_date = ?, end_date = ?,
                status = ?, rolled_over_from = ?, updated_at = ?, is_deleted = ?
            WHERE id = ?
            """,
            (*params, cycle.id),
        )
        return True

    return incoming_updated == row["updated_at"]


def _upsert_expense(conn: sqlite3.Connection, expense: ExpenseRecord) -> bool:
    """Apply LWW upsert for an expense. Returns True if server state matches/accepted."""
    incoming_updated = to_utc_iso(expense.updated_at)
    row = conn.execute(
        "SELECT updated_at FROM expenses WHERE id = ?",
        (expense.id,),
    ).fetchone()

    params = (
        expense.cycle_id,
        expense.item_name,
        expense.amount,
        expense.category,
        to_utc_iso(expense.date),
        expense.note,
        incoming_updated,
        1 if expense.is_deleted else 0,
    )

    if row is None:
        conn.execute(
            """
            INSERT INTO expenses (
                id, cycle_id, item_name, amount, category,
                date, note, updated_at, is_deleted
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (expense.id, *params),
        )
        return True

    if incoming_updated > row["updated_at"]:
        conn.execute(
            """
            UPDATE expenses SET
                cycle_id = ?, item_name = ?, amount = ?, category = ?,
                date = ?, note = ?, updated_at = ?, is_deleted = ?
            WHERE id = ?
            """,
            (*params, expense.id),
        )
        return True

    return incoming_updated == row["updated_at"]


def _row_to_cycle_dict(row: sqlite3.Row) -> dict[str, Any]:
    return {
        "id": row["id"],
        "title": row["title"],
        "amount_received": row["amount_received"],
        "start_date": row["start_date"],
        "end_date": row["end_date"],
        "status": row["status"],
        "rolled_over_from": row["rolled_over_from"],
        "updated_at": row["updated_at"],
        "is_deleted": bool(row["is_deleted"]),
    }


def _row_to_expense_dict(row: sqlite3.Row) -> dict[str, Any]:
    return {
        "id": row["id"],
        "cycle_id": row["cycle_id"],
        "item_name": row["item_name"],
        "amount": row["amount"],
        "category": row["category"],
        "date": row["date"],
        "note": row["note"],
        "updated_at": row["updated_at"],
        "is_deleted": bool(row["is_deleted"]),
    }


@router.post("/push", response_model=SyncPushResponse)
def sync_push(payload: SyncPushRequest) -> SyncPushResponse:
    """Push pending client cycles and expenses using last-write-wins."""
    accepted_cycles: list[str] = []
    accepted_expenses: list[str] = []

    with db_session() as conn:
        try:
            with conn:
                # Upsert cycles before expenses to satisfy foreign key constraints.
                for cycle in payload.cycles:
                    if _upsert_cycle(conn, cycle):
                        accepted_cycles.append(cycle.id)

                for expense in payload.expenses:
                    if _upsert_expense(conn, expense):
                        accepted_expenses.append(expense.id)
        except sqlite3.IntegrityError as exc:
            raise HTTPException(status_code=400, detail=f"Integrity error: {exc}") from exc

    return SyncPushResponse(
        accepted_cycle_ids=accepted_cycles,
        accepted_expense_ids=accepted_expenses,
        server_time=utc_now_iso(),
    )


@router.get("/pull", response_model=SyncPullResponse)
def sync_pull(
    since: str | None = Query(default=None, description="ISO-8601 UTC timestamp"),
) -> SyncPullResponse:
    """Return all cycles and expenses updated after `since` (including tombstones)."""
    since_iso: str | None = None
    if since:
        try:
            parsed = datetime.fromisoformat(since.replace("Z", "+00:00"))
        except ValueError as exc:
            raise HTTPException(status_code=400, detail="Invalid 'since' timestamp") from exc
        since_iso = to_utc_iso(parsed)

    server_time = utc_now_iso()

    with db_session() as conn:
        if since_iso is None:
            cycle_rows = conn.execute(
                "SELECT * FROM cycles ORDER BY updated_at ASC"
            ).fetchall()
            expense_rows = conn.execute(
                "SELECT * FROM expenses ORDER BY updated_at ASC"
            ).fetchall()
        else:
            cycle_rows = conn.execute(
                "SELECT * FROM cycles WHERE updated_at > ? ORDER BY updated_at ASC",
                (since_iso,),
            ).fetchall()
            expense_rows = conn.execute(
                "SELECT * FROM expenses WHERE updated_at > ? ORDER BY updated_at ASC",
                (since_iso,),
            ).fetchall()

    return SyncPullResponse(
        cycles=[_row_to_cycle_dict(r) for r in cycle_rows],
        expenses=[_row_to_expense_dict(r) for r in expense_rows],
        server_time=server_time,
    )
