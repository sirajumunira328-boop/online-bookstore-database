# Online Bookstore

PostgreSQL database for tracking book stock, customer orders and supplier deliveries. The main problem is knowing what needs to be reordered without counting a pending request as stock already received.

## What the database covers

- Catalogue, publishers, customers, orders and reviews
- Stock below the reorder level and orders by customer
- Largest fulfilled order, including ties
- Pending restock requests, approved deliveries and remaining quantities
- Order totals and stock reconciliation

The relationships between the tables are shown in [design notes](docs/design.md).

## Restocking example

Retail Planning has 2 copies available and a reorder level of 9. A request is recorded for 18 copies. It does not increase stock until the delivery arrives.

| Action | Status | Copies in stock |
| --- | --- | ---: |
| Record request | Pending | 2 |
| Approve | Ordered | 2 |
| Receive 7 copies | Partial | 9 |
| Retry the same delivery | Partial | 9 |
| Receive remaining 11 | Received | 20 |

Each delivery has a unique reference. If a delivery is processed twice with the same reference and quantity, the second call does not increase stock again. A request cannot receive more than its outstanding quantity. The function locks the request while checking and recording deliveries, and increments stock in the same transaction.

Run [06_demo.sql](sql/06_demo.sql) to try this sequence without keeping the changes.

## Sample analysis

There are 15 fictional titles and eight orders. Three titles are below their reorder points. Two fulfilled orders tie at $171.00; a cancelled $225.00 order is excluded from that comparison. See [stock shortages](docs/evidence/stock-shortages.csv) and [order summary](docs/evidence/order-status.csv).

## Running the database

Create a fresh PostgreSQL database using pgAdmin, then run these files in Query Tool in order:

1. [01_setup.sql](sql/01_setup.sql): database tables
2. [02_sample_data.sql](sql/02_sample_data.sql): fictional records
3. [03_restock.sql](sql/03_restock.sql): approval, receipt functions and reconciliation views
4. [04_reports.sql](sql/04_reports.sql): business queries
5. [05_checks.sql](sql/05_checks.sql): tests, with rollback

The optional [demo](sql/06_demo.sql) rolls back after showing the request and deliveries. GitHub Actions is configured to run all six scripts and a [two-session test](tests/concurrency.sh) using PostgreSQL 16.

## Limits

The stock model starts from an opening inventory snapshot and tracks incoming deliveries. Historical orders do not deduct stock. Supplier returns, authentication and a storefront are not implemented. Direct manual table changes can bypass the receiving function; the reconciliation views help reveal inconsistencies.

See [design notes](docs/design.md) for the source of the database model and subsequent work.
