-- Restock requests and deliveries are separate records.
BEGIN;
SET LOCAL search_path TO bookstore;

CREATE VIEW restock_progress AS
SELECT r.restock_id, r.book_id, r.publisher_id, r.status,
       r.quantity AS requested,
       COALESCE(SUM(i.quantity), 0) AS received,
       CASE WHEN r.status = 'Cancelled' THEN 0
            ELSE r.quantity - COALESCE(SUM(i.quantity), 0) END AS outstanding
FROM inventory_restock r
LEFT JOIN inventory_receipt i ON i.restock_id = r.restock_id
GROUP BY r.restock_id, r.book_id, r.publisher_id, r.status, r.quantity;

CREATE FUNCTION approve_restock(request_id integer) RETURNS void
LANGUAGE plpgsql SET search_path TO bookstore, pg_temp AS $$
BEGIN
    UPDATE inventory_restock SET status = 'Ordered'
    WHERE restock_id = request_id AND status = 'Pending';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Only pending requests can be approved' USING ERRCODE = '22023';
    END IF;
END;
$$;

CREATE FUNCTION cancel_restock(request_id integer) RETURNS void
LANGUAGE plpgsql SET search_path TO bookstore, pg_temp AS $$
BEGIN
    UPDATE inventory_restock SET status = 'Cancelled'
    WHERE restock_id = request_id AND status IN ('Pending', 'Ordered')
      AND NOT EXISTS (SELECT 1 FROM inventory_receipt WHERE restock_id = request_id);
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Cannot cancel this request' USING ERRCODE = '22023';
    END IF;
END;
$$;

CREATE FUNCTION receive_restock(request_id integer, shipment_ref text, copies integer)
RETURNS TABLE (request_status varchar, received bigint, stock integer, duplicate boolean)
LANGUAGE plpgsql SET search_path TO bookstore, pg_temp AS $$
DECLARE
    req inventory_restock%ROWTYPE;
    previous inventory_receipt%ROWTYPE;
    received_so_far bigint;
    ref text := trim(shipment_ref);
    is_retry boolean := false;
BEGIN
    IF copies IS NULL OR copies <= 0 OR ref IS NULL OR length(ref) NOT BETWEEN 1 AND 80 THEN
        RAISE EXCEPTION 'Enter a delivery reference and a positive quantity' USING ERRCODE = '22023';
    END IF;

    -- Lock the request before reading its deliveries.
    SELECT * INTO req FROM inventory_restock WHERE restock_id = request_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Restock request not found' USING ERRCODE = '22023';
    END IF;
    SELECT COALESCE(SUM(i.quantity), 0) INTO received_so_far
    FROM inventory_receipt i WHERE i.restock_id = request_id;

    SELECT * INTO previous FROM inventory_receipt i WHERE i.delivery_ref = ref;
    IF FOUND THEN
        IF previous.restock_id <> request_id OR previous.quantity <> copies THEN
            RAISE EXCEPTION 'Delivery reference already belongs to another event' USING ERRCODE = '22023';
        END IF;
        is_retry := true;
    ELSE
        IF req.status NOT IN ('Ordered', 'Partial') THEN
            RAISE EXCEPTION 'Request is not open for delivery' USING ERRCODE = '22023';
        END IF;
        IF copies > req.quantity - received_so_far THEN
            RAISE EXCEPTION 'Delivery exceeds remaining quantity' USING ERRCODE = '22023';
        END IF;
        -- The unique key also handles a reference reused on another request.
        INSERT INTO inventory_receipt (delivery_ref, restock_id, quantity)
        VALUES (ref, request_id, copies) ON CONFLICT (delivery_ref) DO NOTHING;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Delivery reference already used' USING ERRCODE = '22023';
        END IF;
        received_so_far := received_so_far + copies;
        UPDATE inventory_restock SET status = CASE
            WHEN received_so_far = req.quantity THEN 'Received' ELSE 'Partial' END
        WHERE restock_id = request_id RETURNING * INTO req;
        -- An increment, rather than replacing a previously read stock count.
        UPDATE book SET stock_quantity = stock_quantity + copies WHERE book_id = req.book_id;
    END IF;

    RETURN QUERY SELECT req.status, received_so_far, b.stock_quantity, is_retry
    FROM book b WHERE b.book_id = req.book_id;
END;
$$;

CREATE VIEW stock_reconciliation AS
SELECT b.book_id, b.stock_quantity,
       b.opening_stock + COALESCE(SUM(i.quantity), 0) AS expected_stock
FROM book b
LEFT JOIN inventory_restock r ON r.book_id = b.book_id
LEFT JOIN inventory_receipt i ON i.restock_id = r.restock_id
GROUP BY b.book_id, b.stock_quantity, b.opening_stock
HAVING b.stock_quantity <> b.opening_stock + COALESCE(SUM(i.quantity), 0);

CREATE VIEW request_exceptions AS
SELECT * FROM restock_progress
WHERE received > requested
   OR (status IN ('Pending', 'Ordered', 'Cancelled') AND received <> 0)
   OR (status = 'Partial' AND NOT (received > 0 AND received < requested))
   OR (status = 'Received' AND received <> requested);

CREATE VIEW order_reconciliation AS
SELECT o.order_id, o.order_total, COALESCE(SUM(d.quantity*d.unit_price), 0) AS line_total
FROM order_header o LEFT JOIN order_detail d ON d.order_id = o.order_id
GROUP BY o.order_id, o.order_total
HAVING COUNT(d.book_id) = 0 OR o.order_total <> COALESCE(SUM(d.quantity*d.unit_price), 0);
COMMIT;
