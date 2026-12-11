import pytest
from fastapi.testclient import TestClient

from app.main import app


@pytest.fixture
def client(tmp_path, monkeypatch):
    """Give each test its own temporary SQLite database."""
    database_path = tmp_path / "test_wiremit.db"

    monkeypatch.setenv("DB_PATH", str(database_path))

    with TestClient(app) as test_client:
        yield test_client


def test_health_endpoint(client):
    response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_create_transfer_successfully(client):
    response = client.post(
        "/transfers",
        json={
            "customer_id": 1,
            "recipient_id": 1,
            "amount": 100,
        },
    )

    assert response.status_code == 201

    data = response.json()

    assert data["customer_id"] == 1
    assert data["recipient_id"] == 1
    assert float(data["amount"]) == 100.00
    assert float(data["fee"]) == 3.00
    assert float(data["total"]) == 103.00
    assert data["status"] == "PENDING"


def test_reject_transfer_below_minimum(client):
    response = client.post(
        "/transfers",
        json={
            "customer_id": 1,
            "recipient_id": 1,
            "amount": 5,
        },
    )

    assert response.status_code == 400
    assert response.json()["detail"] == "Invalid input."


def test_reject_recipient_from_another_customer(client):
    response = client.post(
        "/transfers",
        json={
            "customer_id": 1,
            "recipient_id": 3,
            "amount": 100,
        },
    )

    assert response.status_code == 400
    assert "Recipient does not belong" in response.json()["detail"]


def test_get_existing_transfer(client):
    response = client.get("/transfers/1")

    assert response.status_code == 200
    assert response.json()["id"] == 1


def test_get_nonexistent_transfer(client):
    response = client.get("/transfers/9999")

    assert response.status_code == 404


def test_cancel_pending_transfer(client):
    response = client.patch("/transfers/2/cancel")

    assert response.status_code == 200
    assert response.json()["status"] == "CANCELLED"


def test_cannot_cancel_paid_transfer(client):
    response = client.patch("/transfers/1/cancel")

    assert response.status_code == 409


def test_list_customer_transfers(client):
    response = client.get("/customers/1/transfers")

    assert response.status_code == 200
    assert len(response.json()) == 4


def test_filter_customer_transfers_by_status(client):
    response = client.get(
        "/customers/1/transfers?status=PAID"
    )

    assert response.status_code == 200
    assert all(
        transfer["status"] == "PAID"
        for transfer in response.json()
    )
    
def test_reject_transfer_for_nonexistent_customer(client):
    response = client.post("/transfers", json={
        "customer_id": 9999,
        "recipient_id": 1,
        "amount": 100,
    })

    assert response.status_code == 400


def test_reject_transfer_above_maximum_amount(client):
    response = client.post("/transfers", json={
        "customer_id": 1,
        "recipient_id": 1,
        "amount": 1001,
    })

    assert response.status_code == 400


def test_cannot_cancel_transfer_twice(client):
    first_response = client.patch("/transfers/2/cancel")
    assert first_response.status_code == 200

    second_response = client.patch("/transfers/2/cancel")
    assert second_response.status_code == 409
