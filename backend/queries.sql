-- QUERY 1: Pending transfers older than one hour,
-- including customer and recipient names.

SELECT
    t.id AS transfer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    r.first_name || ' ' || r.last_name AS recipient_name,
    t.amount,
    t.fee,
    t.total,
    t.status,
    t.created_at
FROM transfers t
JOIN customers c ON c.id = t.customer_id
JOIN recipients r ON r.id = t.recipient_id
WHERE t.status = 'PENDING'
  AND t.created_at < datetime('now', '-1 hour')
ORDER BY t.created_at ASC;


-- QUERY 2: Total amount and fees per customer
-- for the current calendar month, highest amount first.

SELECT
    c.id AS customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    SUM(t.amount) AS total_amount_sent,
    SUM(t.fee) AS total_fees_paid,
    SUM(t.total) AS total_including_fees
FROM customers c
JOIN transfers t ON t.customer_id = c.id
WHERE t.created_at >= datetime('now', 'start of month')
  AND t.created_at < datetime('now', 'start of month', '+1 month')
GROUP BY c.id, c.first_name, c.last_name
ORDER BY total_amount_sent DESC;


-- QUERY 3: Customers who have never sent a transfer.

SELECT
    c.id AS customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.phone
FROM customers c
WHERE NOT EXISTS (
    SELECT 1
    FROM transfers t
    WHERE t.customer_id = c.id
)
ORDER BY c.id;