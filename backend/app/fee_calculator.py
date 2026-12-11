from decimal import Decimal, ROUND_HALF_UP


MINIMUM_FEE = Decimal("2.00")
FEE_RATE = Decimal("0.03")
CENT = Decimal("0.01")


def calculate_transfer_fee(amount):
    """
    Calculate a transfer fee.

    Fee = greater of:
    - 3% of the transfer amount
    - $2.00 minimum fee
    """
    amount = Decimal(str(amount))

    if amount <= 0:
        raise ValueError("Transfer amount must be greater than zero.")

    amount = amount.quantize(CENT, rounding=ROUND_HALF_UP)

    percentage_fee = (amount * FEE_RATE).quantize(
        CENT,
        rounding=ROUND_HALF_UP
    )

    return max(percentage_fee, MINIMUM_FEE)


def calculate_transfer_total(amount):
    """Return the transfer amount plus its fee."""
    amount = Decimal(str(amount)).quantize(
        CENT,
        rounding=ROUND_HALF_UP
    )

    fee = calculate_transfer_fee(amount)

    return (amount + fee).quantize(CENT, rounding=ROUND_HALF_UP)