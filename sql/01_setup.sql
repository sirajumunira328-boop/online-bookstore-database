-- Online bookstore. Run in an empty PostgreSQL database.
BEGIN;
CREATE SCHEMA bookstore;
SET LOCAL search_path TO bookstore;

-- ---------------------------------------------------------------------
-- GENRE
-- ---------------------------------------------------------------------
CREATE TABLE genre (
    genre_id      INTEGER      PRIMARY KEY,
    genre_name    VARCHAR(50)  NOT NULL UNIQUE,
    description   VARCHAR(200)
);

-- ---------------------------------------------------------------------
-- PUBLISHER
-- ---------------------------------------------------------------------
CREATE TABLE publisher (
    publisher_id    VARCHAR(10)  PRIMARY KEY,
    publisher_name  VARCHAR(100) NOT NULL,
    contact_name    VARCHAR(100),
    email           VARCHAR(100) UNIQUE,
    phone           VARCHAR(20),
    city            VARCHAR(50),
    state           CHAR(2),
    country         VARCHAR(50)  NOT NULL DEFAULT 'USA'
);

-- ---------------------------------------------------------------------
-- CUSTOMER
-- ---------------------------------------------------------------------
CREATE TABLE customer (
    customer_id      INTEGER      PRIMARY KEY,
    first_name       VARCHAR(50)  NOT NULL,
    last_name        VARCHAR(50)  NOT NULL,
    email            VARCHAR(100) NOT NULL UNIQUE,
    phone            VARCHAR(20),
    street_address   VARCHAR(100),
    city             VARCHAR(50),
    state            CHAR(2),
    zip_code         VARCHAR(10),
    membership_type  VARCHAR(10)  NOT NULL DEFAULT 'Standard'
                     CHECK (membership_type IN ('Standard', 'Premium', 'Student')),
    join_date        DATE         NOT NULL DEFAULT CURRENT_DATE
);

-- ---------------------------------------------------------------------
-- BOOK
-- ---------------------------------------------------------------------
CREATE TABLE book (
    book_id           VARCHAR(10)   PRIMARY KEY,
    isbn              CHAR(13)      UNIQUE,  -- optional for the fictional catalogue
    title             VARCHAR(150)  NOT NULL,
    author            VARCHAR(100)  NOT NULL,
    genre_id          INTEGER       NOT NULL REFERENCES genre (genre_id),
    publisher_id      VARCHAR(10)   NOT NULL REFERENCES publisher (publisher_id),
    book_format       VARCHAR(15)   NOT NULL DEFAULT 'Paperback'
                      CHECK (book_format IN ('Hardcover', 'Paperback', 'Large Print')),
    publication_year  INTEGER       CHECK (publication_year BETWEEN 1900 AND 2100),
    price             NUMERIC(8,2)  NOT NULL CHECK (price > 0),
    stock_quantity    INTEGER       NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    reorder_level     INTEGER       NOT NULL DEFAULT 10 CHECK (reorder_level >= 0),
    opening_stock     INTEGER       NOT NULL CHECK (opening_stock >= 0),
    UNIQUE (book_id, publisher_id)
);

-- ---------------------------------------------------------------------
-- ORDER_HEADER
-- ---------------------------------------------------------------------
CREATE TABLE order_header (
    order_id          INTEGER        PRIMARY KEY,
    customer_id       INTEGER        NOT NULL REFERENCES customer (customer_id),
    order_date        DATE           NOT NULL DEFAULT CURRENT_DATE,
    order_time        TIME           NOT NULL DEFAULT CURRENT_TIME,
    status            VARCHAR(10)    NOT NULL DEFAULT 'Pending'
                      CHECK (status IN ('Pending', 'Shipped', 'Delivered', 'Cancelled')),
    payment_method    VARCHAR(15)    NOT NULL
                      CHECK (payment_method IN ('Credit Card', 'Debit Card', 'PayPal', 'Gift Card')),
    shipping_address  VARCHAR(200),
    order_total       NUMERIC(10,2)  NOT NULL DEFAULT 0 CHECK (order_total >= 0)
);

-- ---------------------------------------------------------------------
-- ORDER_DETAIL  (one row per book on an order)
-- ---------------------------------------------------------------------
CREATE TABLE order_detail (
    order_id    INTEGER       NOT NULL REFERENCES order_header (order_id),
    book_id     VARCHAR(10)   NOT NULL REFERENCES book (book_id),
    quantity    INTEGER       NOT NULL CHECK (quantity > 0),
    unit_price  NUMERIC(8,2)  NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (order_id, book_id)
);

-- ---------------------------------------------------------------------
-- INVENTORY_RESTOCK
-- ---------------------------------------------------------------------
CREATE TABLE inventory_restock (
    restock_id    INTEGER      PRIMARY KEY,
    book_id       VARCHAR(10)  NOT NULL REFERENCES book (book_id),
    publisher_id  VARCHAR(10)  NOT NULL REFERENCES publisher (publisher_id),
    restock_date  DATE         NOT NULL DEFAULT CURRENT_DATE,
    quantity      INTEGER      NOT NULL CHECK (quantity > 0),
    status        VARCHAR(10)  NOT NULL DEFAULT 'Pending'
                  CHECK (status IN ('Pending', 'Ordered', 'Partial', 'Received', 'Cancelled')),
    notes         VARCHAR(200),
    FOREIGN KEY (book_id, publisher_id) REFERENCES book (book_id, publisher_id)
);

-- ---------------------------------------------------------------------
-- BOOK_REVIEW
-- ---------------------------------------------------------------------
CREATE TABLE book_review (
    review_id     INTEGER       PRIMARY KEY,
    book_id       VARCHAR(10)   NOT NULL REFERENCES book (book_id),
    customer_id   INTEGER       NOT NULL REFERENCES customer (customer_id),
    rating        INTEGER       NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_title  VARCHAR(100),
    review_text   VARCHAR(500),
    review_date   DATE          NOT NULL DEFAULT CURRENT_DATE,
    UNIQUE (book_id, customer_id)
);

-- One row per actual shipment, not per restock request.
CREATE TABLE inventory_receipt (
    delivery_ref varchar(80) PRIMARY KEY CHECK (length(trim(delivery_ref)) > 0),
    restock_id integer NOT NULL REFERENCES inventory_restock(restock_id),
    quantity integer NOT NULL CHECK (quantity > 0),
    received_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX order_customer_date_idx ON order_header(customer_id, order_date);
CREATE INDEX detail_book_idx ON order_detail(book_id);
CREATE INDEX restock_book_status_idx ON inventory_restock(book_id, status);
CREATE INDEX receipt_request_idx ON inventory_receipt(restock_id);
COMMIT;
