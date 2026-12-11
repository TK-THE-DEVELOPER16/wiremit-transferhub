
# Wiremit TransferHub

A lightweight money transfer management system developed as part of the Wiremit Graduate Trainee (Engineering) practical assessment.

## Overview

Wiremit TransferHub provides a REST API for managing customers, recipients and money transfers.

The application uses:
- Python and FastAPI for the REST API.
- SQLite for persistent data storage.
- Docker for containerisation.
- Pytest for automated testing.
- GitHub Actions for continuous integration.

## Features

- Create and manage money transfers.
- Validate customers and recipient ownership.
- Calculate transfer fees automatically.
- Retrieve individual transfers.
- Cancel pending transfers.
- Filter customer transfers by status.
- Persist data using a Docker volume.
- Automated tests for fee calculations and API endpoints.

## Technology Stack

| Component | Technology |
|---|---|
| Backend | Python, FastAPI |
| Database | SQLite |
| API documentation | Swagger / OpenAPI |
| Testing | Pytest, HTTPX |
| Containerisation | Docker, Docker Compose |
| CI | GitHub Actions |

## Transfer Fee Calculation

The transfer fee is calculated using:

Fee = MAX(3% of transfer amount, $2.00)

Total = Transfer amount + Fee

Examples:

| Amount | Fee | Total |
|---:|---:|---:|
| $10.00 | $2.00 | $12.00 |
| $50.00 | $2.00 | $52.00 |
| $66.67 | $2.00 | $68.67 |
| $100.00 | $3.00 | $103.00 |
| $1,000.00 | $30.00 | $1,030.00 |

Decimal arithmetic is used to improve monetary precision.

## Project Structure

```text
wiremit-transferhub/
├── .github/
│   └── workflows/
│       └── tests.yml
├── backend/
│   ├── app/
│   │   ├── routers/
│   │   ├── database.py
│   │   ├── fee_calculator.py
│   │   ├── main.py
│   │   └── models.py
│   ├── tests/
│   │   ├── test_fees.py
│   │   └── test_transfers.py
│   ├── Dockerfile
│   ├── requirements.txt
│   ├── schema.sql
│   └── queries.sql
├── flutter_app/
├── .env.example
├── .gitignore
├── docker-compose.yml
└── README.md
```

## Requirements

- Docker Desktop
- Git

## Running the Application

### 1. Clone the repository

```bash
git clone https://github.com/TK-THE-DEVELOPER16/wiremit-transferhub.git
cd wiremit-transferhub
```

### 2. Configure environment variables

Copy `.env.example` to `.env`.

On Windows PowerShell:

```powershell
Copy-Item .env.example .env
```

The default configuration is:

```env
DB_PATH=/app/data/wiremit.db
```

### 3. Start the application

```bash
docker compose up --build -d
```

### 4. Verify the application

Health endpoint:

```text
http://localhost:8000/health
```

Interactive API documentation:

```text
http://localhost:8000/docs
```

### 5. Stop the application

```bash
docker compose down
```

The SQLite database is stored in a named Docker volume and survives container restarts and normal container removal.

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | `/health` | Check API and database health |
| POST | `/transfers` | Create a transfer |
| GET | `/transfers/{id}` | Retrieve a transfer |
| PATCH | `/transfers/{id}/cancel` | Cancel a pending transfer |
| GET | `/customers/{id}/transfers` | List customer transfers |

### Create a Transfer

POST `/transfers`

Example request:

```json
{
  "customer_id": 1,
  "recipient_id": 1,
  "amount": 100
}
```

A successful request returns HTTP 201 and creates a transfer with PENDING status.

Transfer amounts must be between $10 and $1,000.

A recipient must belong to the specified customer.

### Filter Transfers

Example:

```text
GET /customers/1/transfers?status=PAID
```

Supported statuses:

- PENDING
- PAID
- FAILED
- CANCELLED

## Database Design

The database contains three main tables:

- **customers:** Stores customer information.
- **recipients:** Stores recipients associated with customers.
- **transfers:** Stores transfer amounts, fees, totals, statuses and timestamps.

Foreign key constraints enforce relationships, including recipient ownership.

The database schema and sample data are defined in `backend/schema.sql`.

Required assessment queries are available in `backend/queries.sql`.

## Running Automated Tests

Create and activate a Python virtual environment if running tests locally.

Install dependencies:

```bash
pip install -r backend/requirements.txt
```

Run tests from the project root:

```powershell
$env:PYTHONPATH = "$PWD\backend"
pytest backend\tests -v
```

The test suite covers fee calculations, transfer creation, validation, retrieval, cancellation and filtering.

GitHub Actions automatically runs the tests on pushes and pull requests targeting the main branch.

## Design Decisions

SQLite was selected because it provides a lightweight relational database without requiring a separate database server. This simplifies local setup and deployment while still supporting relational constraints and persistent storage.

FastAPI was selected for its automatic API documentation, request validation and Python integration.

Docker Compose provides a consistent way to build and run the API.

## Possible Future Improvements

- Introduce authentication and role-based access control.
- Integrate a payment gateway.
- Add transaction audit logging.
- Introduce structured application logging.
- Add database migration management.
- Deploy the API to a cloud environment.
