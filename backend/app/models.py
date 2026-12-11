from pydantic import BaseModel, Field
from decimal import Decimal
from typing import Optional


class TransferCreate(BaseModel):
    customer_id: int = Field(gt=0)
    recipient_id: int = Field(gt=0)
    amount: Decimal = Field(ge=Decimal("10.00"), le=Decimal("1000.00"))


class TransferResponse(BaseModel):
    id: int
    customer_id: int
    recipient_id: int
    amount: Decimal
    fee: Decimal
    total: Decimal
    status: str
    created_at: str


class HealthResponse(BaseModel):
    status: str


class MessageResponse(BaseModel):
    detail: str