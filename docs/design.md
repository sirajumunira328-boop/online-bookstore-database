# Database and development notes

The starting eight-table schema was supplied for university database work. Sirajum Munira's original analysis compared stock with reorder levels, joined customer and order data, used nested MAX and MIN queries, and recorded a pending restock with INSERT ... RETURNING. This version retains those query methods and table relationships. The original supplied records are not published; the catalogue and orders are fictional replacements.

The database was extended with a receipt table, restocking functions, reconciliation views and automated validation tests, with AI assistance during development. All six SQL scripts passed automated testing on PostgreSQL 16 through GitHub Actions. Separate database sessions were also used to verify that simultaneous deliveries and repeated delivery requests do not produce incorrect inventory counts.

## Relationships

```mermaid
erDiagram
    GENRE ||--o{ BOOK : categorises
    PUBLISHER ||--o{ BOOK : publishes
    CUSTOMER ||--o{ ORDER_HEADER : places
    ORDER_HEADER ||--o{ ORDER_DETAIL : contains
    BOOK ||--o{ ORDER_DETAIL : refers_to
    BOOK ||--o{ INVENTORY_RESTOCK : replenishes
    PUBLISHER ||--o{ INVENTORY_RESTOCK : supplies
    INVENTORY_RESTOCK ||--o{ INVENTORY_RECEIPT : records
    BOOK ||--o{ BOOK_REVIEW : receives
    CUSTOMER ||--o{ BOOK_REVIEW : writes
```

The composite key in `order_detail` allows one line per distinct book in an order. Each line holds its original unit price, separate from the catalogue price. The reconciliation report compares the sum of those lines with the recorded order total.

## Delivery decisions

`inventory_restock` records the intended shipment. `inventory_receipt` records what actually arrived. Partial receipts can be summed to calculate what remains. The delivery reference is the primary key so a retry can be recognised. If the same reference is reused for different quantities or requests, it is rejected.

The function uses `SELECT ... FOR UPDATE` to serialise deliveries to one request. It uses an atomic increment on the book row so that different requests can replenish the same title. The request, receipt row and inventory update commit together. If a statement fails, those changes cannot partially commit. The workflow assumes normal PostgreSQL read-committed transactions; callers using stricter isolation levels may need to retry serialization failures.

Stock reconciliation compares the opening inventory plus recorded receipts with current stock. This is an audit of incoming inventory only. It is not a full stock-movement ledger for sales and returns.
