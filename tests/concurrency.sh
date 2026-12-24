#!/usr/bin/env bash
# Run after setup and checks in a disposable database. Uses two psql sessions.
set -euo pipefail
run_sql() {
    if [[ -n "${POSTGRES_CONTAINER:-}" ]]; then
        docker exec -i "$POSTGRES_CONTAINER" psql -X -U postgres -d bookstore_demo -v ON_ERROR_STOP=1 "$@"
    else
        psql -X -v ON_ERROR_STOP=1 "$@"
    fi
}
# Two fresh requests replenish the same book. One delivery is retried in parallel.
run_sql <<'SQL'
SET search_path TO bookstore;
INSERT INTO inventory_restock(restock_id, book_id, publisher_id, quantity, status)
VALUES (901, 'B01', 'P01', 4, 'Ordered'), (902, 'B01', 'P01', 6, 'Ordered'), (903, 'B01', 'P01', 2, 'Ordered');
SQL
run_sql -c "BEGIN; SELECT * FROM bookstore.receive_restock(901,'CONCURRENT-A',4); SELECT pg_sleep(1); COMMIT;" &
a=$!
run_sql -c "SELECT * FROM bookstore.receive_restock(901,'CONCURRENT-A',4);" &
b=$!
wait "$a"; wait "$b"
run_sql -c "SELECT * FROM bookstore.receive_restock(902,'CONCURRENT-B',6);" &
a=$!
run_sql -c "SELECT * FROM bookstore.receive_restock(903,'CONCURRENT-C',2);" &
b=$!
wait "$a"; wait "$b"
run_sql <<'SQL'
SET search_path TO bookstore;
DO $$ BEGIN
    IF (SELECT stock_quantity FROM book WHERE book_id='B01') IS DISTINCT FROM 15
       OR (SELECT COUNT(*) FROM inventory_receipt WHERE restock_id IN (901,902,903)) <> 3
       OR EXISTS (SELECT 1 FROM stock_reconciliation)
       OR EXISTS (SELECT 1 FROM request_exceptions) THEN
        RAISE EXCEPTION 'Concurrent deliveries did not reconcile';
    END IF;
END; $$;
SQL
