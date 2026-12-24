-- Run after setup. Each check is against the fictional sample records.
BEGIN;
SET LOCAL search_path TO bookstore;
DO $$
DECLARE
    result record;
BEGIN
    IF (SELECT COUNT(*) FROM book) <> 15
       OR (SELECT COUNT(*) FROM book WHERE stock_quantity < reorder_level) <> 3
       OR (SELECT MAX(order_total) FROM order_header WHERE status IN ('Shipped','Delivered')) IS DISTINCT FROM 171.00
       OR (SELECT SUM(order_total) FROM order_header WHERE status IN ('Shipped','Delivered')) IS DISTINCT FROM 552.50 THEN
        RAISE EXCEPTION 'Unexpected report results';
    END IF;
    IF EXISTS (SELECT 1 FROM order_reconciliation) THEN
        RAISE EXCEPTION 'Order totals do not agree with their details';
    END IF;

    -- Recording a request is not a delivery.
    INSERT INTO inventory_restock (restock_id, book_id, publisher_id, quantity, status, notes)
    VALUES (599, 'B08', 'P01', 7, 'Pending', 'Additional request')
    RETURNING restock_id, book_id, quantity, status INTO result;
    IF result.status <> 'Pending' OR (SELECT stock_quantity FROM book WHERE book_id = 'B08') <> 2 THEN
        RAISE EXCEPTION 'New request changed stock';
    END IF;
    BEGIN
        PERFORM receive_restock(501, 'PENDING', 1);
        RAISE EXCEPTION 'Accepted an unapproved delivery';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
    PERFORM approve_restock(501);

    -- Two deliveries with a retry in between.
    SELECT * INTO result FROM receive_restock(501, 'D-501-A', 7);
    IF result.request_status <> 'Partial' OR result.received <> 7 OR result.stock <> 9 OR result.duplicate THEN
        RAISE EXCEPTION 'Incorrect partial receipt';
    END IF;
    SELECT * INTO result FROM receive_restock(501, 'D-501-A', 7);
    IF NOT result.duplicate OR result.received <> 7 OR result.stock <> 9 THEN
        RAISE EXCEPTION 'Retry changed stock';
    END IF;
    BEGIN
        PERFORM receive_restock(501, 'D-501-A', 8);
        RAISE EXCEPTION 'Conflicting retry accepted';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
    BEGIN
        PERFORM receive_restock(502, 'D-501-A', 7);
        RAISE EXCEPTION 'Delivery reference reused';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
    BEGIN
        PERFORM receive_restock(501, 'D-501-C', 12);
        RAISE EXCEPTION 'Over-delivery accepted';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
    BEGIN
        PERFORM cancel_restock(501);
        RAISE EXCEPTION 'Partial shipment cancelled';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
    SELECT * INTO result FROM receive_restock(501, 'D-501-B', 11);
    IF result.request_status <> 'Received' OR result.received <> 18 OR result.stock <> 20 THEN
        RAISE EXCEPTION 'Incorrect final receipt';
    END IF;
    SELECT * INTO result FROM receive_restock(501, 'D-501-A', 7);
    IF NOT result.duplicate OR result.stock <> 20 THEN
        RAISE EXCEPTION 'Closed request retry failed';
    END IF;
    PERFORM cancel_restock(502);
    BEGIN
        PERFORM receive_restock(502, 'CANCELLED', 1);
        RAISE EXCEPTION 'Cancelled request accepted delivery';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    -- Catalogue price changes should never rewrite an old order.
    UPDATE book SET price = 50 WHERE book_id = 'B10';
    IF EXISTS (SELECT 1 FROM order_reconciliation) THEN
        RAISE EXCEPTION 'Existing order changed after price update';
    END IF;
    IF EXISTS (SELECT 1 FROM stock_reconciliation) OR EXISTS (SELECT 1 FROM request_exceptions) THEN
        RAISE EXCEPTION 'Receipt ledger inconsistent';
    END IF;
    UPDATE book SET stock_quantity = stock_quantity + 1 WHERE book_id = 'B08';
    IF NOT EXISTS (SELECT 1 FROM stock_reconciliation WHERE book_id = 'B08') THEN
        RAISE EXCEPTION 'Unrecorded stock movement not detected';
    END IF;
    BEGIN
        UPDATE book SET stock_quantity = -1 WHERE book_id = 'B01';
        RAISE EXCEPTION 'Negative inventory accepted';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO inventory_restock(restock_id, book_id, publisher_id, quantity)
        VALUES (598, 'B01', 'P02', 1);
        RAISE EXCEPTION 'Wrong publisher accepted';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    RAISE NOTICE 'Bookstore checks passed';
END;
$$;
ROLLBACK;
