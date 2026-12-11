-- Wiremit TransferHub
-- SQLite database schema and sample data

PRAGMA foreign_keys = ON;

-- CUSTOMERS
CREATE TABLE IF NOT EXISTS customers (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    phone TEXT NOT NULL UNIQUE,
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- RECIPIENTS
CREATE TABLE IF NOT EXISTS recipients (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    customer_id INTEGER NOT NULL,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    phone TEXT NOT NULL,
    country TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (customer_id)
        REFERENCES customers(id) ON DELETE RESTRICT,

    UNIQUE (id, customer_id)
);

-- TRANSFERS
CREATE TABLE IF NOT EXISTS transfers (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    customer_id INTEGER NOT NULL,
    recipient_id INTEGER NOT NULL,
    amount NUMERIC NOT NULL CHECK (amount BETWEEN 10 AND 1000),
    fee NUMERIC NOT NULL CHECK (fee >= 0),
    total NUMERIC NOT NULL,
    status TEXT NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'PAID', 'FAILED', 'CANCELLED')),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CHECK (total = amount + fee),

    FOREIGN KEY (customer_id)
        REFERENCES customers(id) ON DELETE RESTRICT,

    FOREIGN KEY (recipient_id, customer_id)
        REFERENCES recipients(id, customer_id) ON DELETE RESTRICT
);

-- INDEXES
CREATE INDEX IF NOT EXISTS idx_transfers_customer
    ON transfers(customer_id);

CREATE INDEX IF NOT EXISTS idx_transfers_status_created
    ON transfers(status, created_at);

CREATE INDEX IF NOT EXISTS idx_transfers_recipient
    ON transfers(recipient_id);

-- SAMPLE CUSTOMERS
INSERT OR IGNORE INTO customers
    (id, first_name, last_name, email, phone)
VALUES
    (1, 'Takudzwa', 'Moyo', 'takudzwa@example.com', '+263771000001'),
    (2, 'Rudo', 'Ndlovu', 'rudo@example.com', '+263771000002'),
    (3, 'Tinashe', 'Dube', 'tinashe@example.com', '+263771000003'),
    (4, 'Farai', 'Chikore', 'farai@example.com', '+263771000004');

-- SAMPLE RECIPIENTS
INSERT OR IGNORE INTO recipients
    (id, customer_id, first_name, last_name, phone, country)
VALUES
    (1, 1, 'John', 'Moyo', '+447700900001', 'United Kingdom'),
    (2, 1, 'Mary', 'Moyo', '+447700900002', 'United Kingdom'),
    (3, 2, 'Peter', 'Ndlovu', '+27123450001', 'South Africa'),
    (4, 3, 'Grace', 'Dube', '+12025550001', 'United States'),
    (5, 4, 'Blessing', 'Chikore', '+61400000001', 'Australia');

-- SAMPLE TRANSFERS
-- Dates are relative to the time the schema is executed.
INSERT OR IGNORE INTO transfers
    (id, customer_id, recipient_id, amount, fee, total, status, created_at)
VALUES
    (1, 1, 1, 100.00, 3.00, 103.00, 'PAID', datetime('now', '-5 days')),
    (2, 1, 2, 50.00, 2.00, 52.00, 'PENDING', datetime('now', '-2 hours')),
    (3, 1, 1, 200.00, 6.00, 206.00, 'FAILED', datetime('now', '-3 days')),
    (4, 1, 2, 25.00, 2.00, 27.00, 'CANCELLED', datetime('now', '-1 day')),
    (5, 2, 3, 500.00, 15.00, 515.00, 'PAID', datetime('now', '-10 days')),
    (6, 2, 3, 10.00, 2.00, 12.00, 'PENDING', datetime('now', '-90 minutes')),
    (7, 2, 3, 75.00, 2.25, 77.25, 'PAID', datetime('now', '-2 days')),
    (8, 3, 4, 1000.00, 30.00, 1030.00, 'PENDING', datetime('now', '-30 minutes')),
    (9, 3, 4, 66.67, 2.00, 68.67, 'FAILED', datetime('now', '-4 days')),
    (10, 3, 4, 150.00, 4.50, 154.50, 'PAID', datetime('now', '-1 day'));