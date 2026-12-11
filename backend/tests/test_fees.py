from decimal import Decimal

from app.fee_calculator import (
    calculate_transfer_fee,
    calculate_transfer_total,
)


def test_minimum_fee_for_small_transfer():
    assert calculate_transfer_fee(10) == Decimal("2.00")


def test_minimum_fee_for_50():
    assert calculate_transfer_fee(50) == Decimal("2.00")


def test_minimum_fee_for_66_67():
    assert calculate_transfer_fee(66.67) == Decimal("2.00")


def test_percentage_fee_for_100():
    assert calculate_transfer_fee(100) == Decimal("3.00")


def test_percentage_fee_for_1000():
    assert calculate_transfer_fee(1000) == Decimal("30.00")


def test_transfer_total():
    assert calculate_transfer_total(100) == Decimal("103.00")