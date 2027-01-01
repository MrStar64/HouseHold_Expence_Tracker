from fastapi.testclient import TestClient


def test_health(client: TestClient) -> None:
    resp = client.get("/health")
    assert resp.status_code == 200
    body = resp.json()
    assert body["status"] == "ok"
    assert body["server_time"].endswith("Z")


def test_push_and_pull_lww_and_tombstones(client: TestClient) -> None:
    cycle_id = "11111111-1111-4111-8111-111111111111"
    expense_id = "22222222-2222-4222-8222-222222222222"

    # 1. Initial push
    push_resp = client.post(
        "/sync/push",
        json={
            "cycles": [
                {
                    "id": cycle_id,
                    "title": "Jan Cycle",
                    "amount_received": 5000.0,
                    "start_date": "2027-01-01T00:00:00Z",
                    "end_date": None,
                    "status": "active",
                    "rolled_over_from": None,
                    "updated_at": "2027-01-01T10:00:00Z",
                    "is_deleted": False,
                }
            ],
            "expenses": [
                {
                    "id": expense_id,
                    "cycle_id": cycle_id,
                    "item_name": "Milk & Bread",
                    "amount": 120.0,
                    "category": "Dairy",
                    "date": "2027-01-01T09:00:00Z",
                    "note": None,
                    "updated_at": "2027-01-01T10:00:00Z",
                    "is_deleted": False,
                }
            ],
        },
    )
    assert push_resp.status_code == 200
    assert push_resp.json()["accepted_cycle_ids"] == [cycle_id]
    assert push_resp.json()["accepted_expense_ids"] == [expense_id]

    # 2. Stale update should NOT overwrite (LWW)
    stale_resp = client.post(
        "/sync/push",
        json={
            "cycles": [],
            "expenses": [
                {
                    "id": expense_id,
                    "cycle_id": cycle_id,
                    "item_name": "Stale Item",
                    "amount": 999.0,
                    "category": "Other",
                    "date": "2027-01-01T09:00:00Z",
                    "note": "old",
                    "updated_at": "2027-01-01T09:30:00Z",
                    "is_deleted": False,
                }
            ],
        },
    )
    assert stale_resp.status_code == 200
    assert stale_resp.json()["accepted_expense_ids"] == []

    # 3. Newer soft-delete tombstone SHOULD overwrite
    delete_resp = client.post(
        "/sync/push",
        json={
            "cycles": [],
            "expenses": [
                {
                    "id": expense_id,
                    "cycle_id": cycle_id,
                    "item_name": "Milk & Bread",
                    "amount": 120.0,
                    "category": "Dairy",
                    "date": "2027-01-01T09:00:00Z",
                    "note": None,
                    "updated_at": "2027-01-01T11:00:00Z",
                    "is_deleted": True,
                }
            ],
        },
    )
    assert delete_resp.status_code == 200
    assert delete_resp.json()["accepted_expense_ids"] == [expense_id]

    # 4. Pull since 10:30 should return only the updated expense tombstone, not the cycle
    pull_resp = client.get("/sync/pull", params={"since": "2027-01-01T10:30:00Z"})
    assert pull_resp.status_code == 200
    pull_body = pull_resp.json()
    assert pull_body["cycles"] == []
    assert len(pull_body["expenses"]) == 1
    assert pull_body["expenses"][0]["id"] == expense_id
    assert pull_body["expenses"][0]["is_deleted"] is True

    # 5. Full pull (no since) returns both cycle and expense
    full_pull = client.get("/sync/pull")
    assert full_pull.status_code == 200
    assert len(full_pull.json()["cycles"]) == 1
    assert len(full_pull.json()["expenses"]) == 1


def test_push_expense_missing_cycle_returns_400(client: TestClient) -> None:
    resp = client.post(
        "/sync/push",
        json={
            "cycles": [],
            "expenses": [
                {
                    "id": "33333333-3333-4333-8333-333333333333",
                    "cycle_id": "missing-cycle",
                    "item_name": "Rice",
                    "amount": 500.0,
                    "category": "Groceries",
                    "date": "2027-01-01T09:00:00Z",
                    "note": None,
                    "updated_at": "2027-01-01T10:00:00Z",
                    "is_deleted": False,
                }
            ],
        },
    )
    assert resp.status_code == 400
