from contextlib import asynccontextmanager
from decimal import Decimal, ROUND_HALF_UP
from typing import Optional
from fastapi.middleware.cors import CORSMiddleware

import sqlite3

from fastapi import FastAPI, HTTPException, Query, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from fastapi.encoders import jsonable_encoder
from app.database import get_connection, init_db
from app.fee_calculator import calculate_transfer_fee
from app.models import TransferCreate, TransferResponse


CENT = Decimal("0.01")

ALLOWED_STATUSES = {
    "PENDING",
    "PAID",
    "FAILED",
    "CANCELLED",
}


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Initialise the database when the API starts."""
    init_db()
    yield


app = FastAPI(
    title="Wiremit TransferHub API",
    description="A simple money transfer management API.",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:60136",
    ],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)
# The practical requires invalid input to return HTTP 400.
@app.exception_handler(RequestValidationError)
async def validation_exception_handler(
    request: Request,
    exc: RequestValidationError
):
    return JSONResponse(
        status_code=400,
        content=jsonable_encoder({
            "detail": "Invalid input.",
            "errors": exc.errors(),
        }),
    )


def row_to_transfer(row):
    """Convert a database row into an API response dictionary."""
    return {
        "id": row["id"],
        "customer_id": row["customer_id"],
        "recipient_id": row["recipient_id"],
        "amount": Decimal(str(row["amount"])).quantize(CENT),
        "fee": Decimal(str(row["fee"])).quantize(CENT),
        "total": Decimal(str(row["total"])).quantize(CENT),
        "status": row["status"],
        "created_at": row["created_at"],
    }


@app.get("/health")
def health_check():
    """Check that the API and database are available."""
    try:
        connection = get_connection()
        connection.execute("SELECT 1")
        connection.close()

        return {"status": "ok"}

    except sqlite3.Error:
        raise HTTPException(
            status_code=503,
            detail="Database is unavailable.",
        )


@app.post(
    "/transfers",
    response_model=TransferResponse,
    status_code=201,
)
def create_transfer(transfer: TransferCreate):
    """Create a new pending transfer."""
    amount = Decimal(str(transfer.amount)).quantize(
        CENT,
        rounding=ROUND_HALF_UP,
    )

    fee = calculate_transfer_fee(amount)
    total = (amount + fee).quantize(CENT)

    connection = get_connection()

    try:
        # Confirm that the customer exists.
        customer = connection.execute(
            "SELECT id FROM customers WHERE id = ?",
            (transfer.customer_id,),
        ).fetchone()

        if customer is None:
            raise HTTPException(
                status_code=400,
                detail="Customer does not exist.",
            )

        # Confirm that the recipient belongs to this customer.
        recipient = connection.execute(
            """
            SELECT id FROM recipients
            WHERE id = ? AND customer_id = ?
            """,
            (transfer.recipient_id, transfer.customer_id),
        ).fetchone()

        if recipient is None:
            raise HTTPException(
                status_code=400,
                detail="Recipient does not belong to this customer.",
            )

        cursor = connection.execute(
            """
            INSERT INTO transfers
                (customer_id, recipient_id, amount, fee, total, status)
            VALUES (?, ?, ?, ?, ?, 'PENDING')
            """,
            (
                transfer.customer_id,
                transfer.recipient_id,
                str(amount),
                str(fee),
                str(total),
            ),
        )

        connection.commit()
        transfer_id = cursor.lastrowid

        row = connection.execute(
            "SELECT * FROM transfers WHERE id = ?",
            (transfer_id,),
        ).fetchone()

        return row_to_transfer(row)

    finally:
        connection.close()


@app.get(
    "/transfers/{transfer_id}",
    response_model=TransferResponse,
)
def get_transfer(transfer_id: int):
    """Retrieve one transfer by its ID."""
    connection = get_connection()

    try:
        row = connection.execute(
            "SELECT * FROM transfers WHERE id = ?",
            (transfer_id,),
        ).fetchone()

        if row is None:
            raise HTTPException(
                status_code=404,
                detail="Transfer not found.",
            )

        return row_to_transfer(row)

    finally:
        connection.close()


@app.patch("/transfers/{transfer_id}/cancel")
def cancel_transfer(transfer_id: int):
    """Cancel a transfer only if it is still pending."""
    connection = get_connection()

    try:
        row = connection.execute(
            "SELECT * FROM transfers WHERE id = ?",
            (transfer_id,),
        ).fetchone()

        if row is None:
            raise HTTPException(
                status_code=404,
                detail="Transfer not found.",
            )

        if row["status"] != "PENDING":
            raise HTTPException(
                status_code=409,
                detail="Only pending transfers can be cancelled.",
            )

        connection.execute(
            """
            UPDATE transfers
            SET status = 'CANCELLED'
            WHERE id = ? AND status = 'PENDING'
            """,
            (transfer_id,),
        )

        connection.commit()

        updated_row = connection.execute(
            "SELECT * FROM transfers WHERE id = ?",
            (transfer_id,),
        ).fetchone()

        return row_to_transfer(updated_row)

    finally:
        connection.close()


@app.get(
    "/customers/{customer_id}/transfers",
    response_model=list[TransferResponse],
)
def get_customer_transfers(
    customer_id: int,
    status: Optional[str] = Query(default=None),
):
    """List a customer's transfers, newest first."""
    connection = get_connection()

    try:
        customer = connection.execute(
            "SELECT id FROM customers WHERE id = ?",
            (customer_id,),
        ).fetchone()

        if customer is None:
            raise HTTPException(
                status_code=404,
                detail="Customer not found.",
            )

        if status is not None:
            status = status.upper()

            if status not in ALLOWED_STATUSES:
                raise HTTPException(
                    status_code=400,
                    detail="Invalid transfer status.",
                )

            rows = connection.execute(
                """
                SELECT * FROM transfers
                WHERE customer_id = ? AND status = ?
                ORDER BY created_at DESC, id DESC
                """,
                (customer_id, status),
            ).fetchall()

        else:
            rows = connection.execute(
                """
                SELECT * FROM transfers
                WHERE customer_id = ?
                ORDER BY created_at DESC, id DESC
                """,
                (customer_id,),
            ).fetchall()

        return [row_to_transfer(row) for row in rows]

    finally:
        connection.close()