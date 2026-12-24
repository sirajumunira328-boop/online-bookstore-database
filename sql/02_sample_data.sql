-- Fictional records for local testing. No customer addresses or phone numbers.
BEGIN;
SET LOCAL search_path TO bookstore;

INSERT INTO genre (genre_id, genre_name, description) VALUES
    (1, 'Technology', 'Computing and engineering'),
    (2, 'Fiction', 'Novels and short stories'),
    (3, 'Business', 'Operations and management'),
    (4, 'Science', 'Science and mathematics');

INSERT INTO publisher (publisher_id, publisher_name, city, state) VALUES
    ('P01', 'Juniper Press', 'Boston', 'MA'),
    ('P02', 'Orchard House', 'New Haven', 'CT'),
    ('P03', 'Elm Academic', 'Hartford', 'CT'),
    ('P04', 'Clearwater Books', 'Providence', 'RI');

INSERT INTO customer (customer_id, first_name, last_name, email, membership_type, join_date) VALUES
    (1, 'Demo', 'Customer 1', 'customer1@example.invalid', 'Standard', '2026-01-01'),
    (2, 'Demo', 'Customer 2', 'customer2@example.invalid', 'Premium', '2026-01-01'),
    (3, 'Demo', 'Customer 3', 'customer3@example.invalid', 'Student', '2026-01-01'),
    (4, 'Demo', 'Customer 4', 'customer4@example.invalid', 'Standard', '2026-01-01'),
    (5, 'Demo', 'Customer 5', 'customer5@example.invalid', 'Premium', '2026-01-01'),
    (6, 'Demo', 'Customer 6', 'customer6@example.invalid', 'Student', '2026-01-01');

INSERT INTO book (book_id, title, author, genre_id, publisher_id, book_format, publication_year, price, stock_quantity, reorder_level, opening_stock) VALUES
    ('B01', 'Query Design Notes', 'N. Hart', 1, 'P01', 'Hardcover', 2025, 32.00, 3, 12, 3),
    ('B02', 'The Winter Lantern', 'S. Lane', 2, 'P02', 'Paperback', 2025, 18.50, 19, 8, 19),
    ('B03', 'Small Business Records', 'J. Moss', 3, 'P01', 'Paperback', 2025, 24.00, 12, 8, 12),
    ('B04', 'Numbers and Networks', 'R. Young', 4, 'P03', 'Hardcover', 2025, 42.50, 4, 10, 4),
    ('B05', 'Introductory Data Models', 'T. Finn', 1, 'P03', 'Paperback', 2025, 36.00, 8, 8, 8),
    ('B06', 'Coastal Stories', 'E. Hale', 2, 'P04', 'Paperback', 2025, 16.00, 14, 7, 14),
    ('B07', 'Applied Statistics Notes', 'A. Hill', 4, 'P03', 'Hardcover', 2025, 28.00, 20, 10, 20),
    ('B08', 'Retail Planning', 'J. Moss', 3, 'P01', 'Paperback', 2025, 22.00, 2, 9, 2),
    ('B09', 'A Map of Rain', 'L. Cole', 2, 'P02', 'Paperback', 2025, 19.00, 11, 6, 11),
    ('B10', 'Systems and Storage', 'N. Hart', 1, 'P01', 'Hardcover', 2025, 45.00, 16, 10, 16),
    ('B11', 'The Quiet Street', 'S. Lane', 2, 'P04', 'Paperback', 2025, 14.50, 9, 5, 9),
    ('B12', 'Logic Workbook', 'R. Young', 4, 'P03', 'Paperback', 2025, 26.00, 15, 7, 15),
    ('B13', 'Practical Bookkeeping', 'J. Moss', 3, 'P02', 'Hardcover', 2025, 29.00, 13, 8, 13),
    ('B14', 'Working with Records', 'T. Finn', 1, 'P03', 'Paperback', 2025, 38.00, 7, 6, 7),
    ('B15', 'Field Notes', 'A. Hill', 4, 'P04', 'Paperback', 2025, 21.00, 22, 10, 22);

INSERT INTO order_header (order_id, customer_id, order_date, order_time, status, payment_method, order_total) VALUES
    (101, 1, '2026-10-03', '10:00:00', 'Delivered', 'Credit Card', 82.50),
    (102, 2, '2026-10-06', '10:00:00', 'Shipped', 'PayPal', 171.00),
    (103, 3, '2026-10-10', '10:00:00', 'Delivered', 'Debit Card', 80.00),
    (104, 4, '2026-10-12', '10:00:00', 'Pending', 'Gift Card', 68.00),
    (105, 5, '2026-10-14', '10:00:00', 'Cancelled', 'Credit Card', 225.00),
    (106, 6, '2026-10-18', '10:00:00', 'Delivered', 'Debit Card', 48.00),
    (107, 1, '2026-10-20', '10:00:00', 'Shipped', 'PayPal', 171.00),
    (108, 2, '2026-10-23', '10:00:00', 'Pending', 'Credit Card', 38.00);

INSERT INTO order_detail (order_id, book_id, quantity, unit_price) VALUES
    (101, 'B01', 2, 32.00),
    (101, 'B02', 1, 18.50),
    (102, 'B10', 3, 45.00),
    (102, 'B05', 1, 36.00),
    (103, 'B07', 1, 28.00),
    (103, 'B12', 2, 26.00),
    (104, 'B03', 1, 24.00),
    (104, 'B08', 2, 22.00),
    (105, 'B10', 5, 45.00),
    (106, 'B11', 2, 14.50),
    (106, 'B09', 1, 19.00),
    (107, 'B10', 3, 45.00),
    (107, 'B05', 1, 36.00),
    (108, 'B14', 1, 38.00);

INSERT INTO inventory_restock (restock_id, book_id, publisher_id, restock_date, quantity, status, notes) VALUES
    (501, 'B08', 'P01', '2026-10-25', 18, 'Pending', 'Low stock'),
    (502, 'B01', 'P01', '2026-10-25', 12, 'Ordered', 'Stock running low'),
    (503, 'B04', 'P03', '2026-10-26', 10, 'Ordered', 'Upcoming demand'),
    (504, 'B06', 'P04', '2026-10-26', 6, 'Cancelled', 'Request withdrawn');

INSERT INTO book_review (review_id, book_id, customer_id, rating, review_title, review_date) VALUES
    (1, 'B01', 1, 5, 'Useful examples', '2026-10-10'),
    (2, 'B02', 1, 4, 'Enjoyable read', '2026-10-11'),
    (3, 'B05', 2, 4, 'Clear explanations', '2026-10-16'),
    (4, 'B07', 3, 5, 'Good reference', '2026-10-20');

COMMIT;
