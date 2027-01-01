from datetime import datetime
from typing import Literal

from pydantic import BaseModel, Field


class CycleRecord(BaseModel):
    """Cycle payload shared between push and pull endpoints."""

    id: str = Field(..., min_length=1)
    title: str
    amount_received: float = Field(..., ge=0)
    start_date: datetime
    end_date: datetime | None = None
    status: Literal["active", "closed"]
    rolled_over_from: str | None = None
    updated_at: datetime
    is_deleted: bool = False


class ExpenseRecord(BaseModel):
    """Expense payload shared between push and pull endpoints."""

    id: str = Field(..., min_length=1)
    cycle_id: str = Field(..., min_length=1)
    item_name: str
    amount: float = Field(..., ge=0)
    category: str
    date: datetime
    note: str | None = None
    updated_at: datetime
    is_deleted: bool = False


class SyncPushRequest(BaseModel):
    cycles: list[CycleRecord] = Field(default_factory=list)
    expenses: list[ExpenseRecord] = Field(default_factory=list)


class SyncPushResponse(BaseModel):
    accepted_cycle_ids: list[str]
    accepted_expense_ids: list[str]
    server_time: str


class SyncPullResponse(BaseModel):
    cycles: list[dict]
    expenses: list[dict]
    server_time: str


class HealthResponse(BaseModel):
    status: str
    server_time: str
