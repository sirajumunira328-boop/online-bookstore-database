SET search_path TO bookstore;

-- Catalogue and reorder levels
SELECT book_id, title, price, stock_quantity, reorder_level
FROM book ORDER BY book_id;

SELECT book_id, title, stock_quantity, reorder_level,
       reorder_level - stock_quantity AS shortage
FROM book
WHERE stock_quantity < reorder_level
ORDER BY shortage DESC, title;

-- Customer order history, including cancelled orders
SELECT o.order_id, o.order_date,
       c.first_name, c.last_name, o.status, o.order_total
FROM order_header o
JOIN customer c ON o.customer_id = c.customer_id
ORDER BY o.order_date DESC, o.order_id DESC;

-- Largest fulfilled order. Keep all customers when the amounts tie.
SELECT customer_id, first_name, last_name
FROM customer
WHERE customer_id IN (
    SELECT customer_id
    FROM order_header
    WHERE status IN ('Shipped', 'Delivered') AND order_total = (
        SELECT MAX(order_total)
        FROM order_header WHERE status IN ('Shipped', 'Delivered')
    )
);

-- Lowest stock level, including ties
SELECT book_id, title
FROM book
WHERE stock_quantity = (
    SELECT MIN(stock_quantity)
    FROM book
);

-- Reports added for the portfolio edition.
SELECT status, COUNT(*) AS orders, SUM(order_total) AS total
FROM order_header GROUP BY status ORDER BY status;

SELECT b.title, p.publisher_name, r.status, r.requested, r.received, r.outstanding
FROM restock_progress r
JOIN book b ON b.book_id = r.book_id
JOIN publisher p ON p.publisher_id = r.publisher_id
ORDER BY r.restock_id;

-- Compare actual stock with confirmed incoming stock; pending is shown separately.
WITH incoming AS (
    SELECT book_id,
           SUM(CASE WHEN status IN ('Ordered', 'Partial') THEN outstanding ELSE 0 END) AS confirmed,
           SUM(CASE WHEN status = 'Pending' THEN outstanding ELSE 0 END) AS pending
    FROM restock_progress GROUP BY book_id
)
SELECT b.book_id, b.title, b.stock_quantity, b.reorder_level,
       COALESCE(i.confirmed, 0) AS confirmed_incoming,
       COALESCE(i.pending, 0) AS pending_approval,
       GREATEST(b.reorder_level - b.stock_quantity - COALESCE(i.confirmed, 0), 0) AS remaining_gap
FROM book b LEFT JOIN incoming i ON i.book_id = b.book_id
WHERE b.stock_quantity < b.reorder_level
ORDER BY remaining_gap DESC, b.title;

SELECT * FROM order_reconciliation;
SELECT * FROM stock_reconciliation;
SELECT * FROM request_exceptions;
RESET search_path;
