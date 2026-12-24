-- Try the original request-and-RETURNING idea with a new sample title.
-- Roll back afterwards so the demonstration is repeatable.
BEGIN;
SET LOCAL search_path TO bookstore;
INSERT INTO inventory_restock (restock_id, book_id, publisher_id, quantity, notes)
VALUES (510, 'B08', 'P01', 18, 'Replenish low stock')
RETURNING restock_id, book_id, publisher_id, quantity, status;
SELECT stock_quantity FROM book WHERE book_id = 'B08';
SELECT approve_restock(510);
SELECT * FROM receive_restock(510, 'SHIP-510-1', 7);
SELECT * FROM receive_restock(510, 'SHIP-510-1', 7);
SELECT * FROM receive_restock(510, 'SHIP-510-2', 11);
SELECT * FROM restock_progress WHERE restock_id = 510;
SELECT * FROM inventory_receipt WHERE restock_id = 510 ORDER BY delivery_ref;
ROLLBACK;
