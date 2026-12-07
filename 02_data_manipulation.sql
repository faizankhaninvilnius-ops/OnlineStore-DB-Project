/* =====================================================================
   DATABASE PROJECT: "OnlineStore"
   File 02 of 05: DATA MANIPULATION (INSERT, UPDATE, DELETE, TRUNCATE)
   Run file 01 first.
   ===================================================================== */
USE OnlineStore;
GO

/* =====================================================================
   PART A. INSERT: multi-row inserts
   One INSERT statement with many rows after VALUES (...), (...), ...
   This is faster and shorter than one INSERT per row.
   We never write the id: IDENTITY fills it in (1, 2, 3, ...).
   Parent tables are filled first (Categories, Customers), then the
   tables that point to them (Products, Orders, OrderItems).
   ===================================================================== */

INSERT INTO Categories (name, description) VALUES
('Electronics',    'Phones, laptops, headphones and accessories'),
('Clothing',       'Clothes and shoes for men and women'),
('Home & Kitchen', 'Things for cooking and for the house'),
('Books',          'Printed books'),
('Sports',         'Sports equipment and fitness'),
('Toys',           'Toys and games for children');   -- no products yet

INSERT INTO Customers (first_name, last_name, email, phone, birth_date, is_active, registered_at) VALUES
('Jonas',   'Petraitis',  'jonas.petraitis@mail.com',  '+37061234567', '1998-04-12', 1, '2026-01-15 10:30'),
('Ana',     'Kowalska',   'ana.kowalska@mail.com',     '+48501234567', '2001-09-03', 1, '2026-02-02 14:05'),
('Lukas',   'Schmidt',    'lukas.schmidt@mail.com',    NULL,           '1995-12-20', 1, '2026-02-20 09:12'),
('Emma',    'Johnson',    'emma.johnson@mail.com',     '+37062223344', '2003-06-30', 1, '2026-03-11 18:40'),
('Ali',     'Khan',       'ali.khan@mail.com',         '+37069998877', '1999-01-25', 1, '2026-04-01 12:00'),
('Greta',   'Kazlauske',  'greta.kazlauske@mail.com',  '+37065554433', '2000-11-08', 1, '2026-05-17 16:25'),
('Marco',   'Rossi',      'marco.rossi@mail.com',      '+39331234567', '1997-02-14', 1, '2026-06-09 11:11'), -- no orders
('Old',     'Account',    'old.account@mail.com',      NULL,           NULL,         0, '2025-03-01 08:00'); -- inactive

INSERT INTO Products (sku, name, price, stock, category_id, created_at) VALUES
('EL-001', 'Smartphone X',          599.99,  25, 1, '2026-01-10'),
('EL-002', 'Wireless Earbuds',       89.99,  60, 1, '2026-01-10'),
('EL-003', 'Laptop Pro 14',        1199.00,  10, 1, '2026-01-12'),
('CL-001', 'Blue Jeans',             49.99,  80, 2, '2026-01-20'),
('CL-002', 'Winter Jacket',         129.50,  30, 2, '2026-01-20'),
('CL-003', 'Running Shoes',          79.90,  45, 2, '2026-02-01'),
('HK-001', 'Coffee Maker',           69.99,  20, 3, '2026-02-05'),
('HK-002', 'Cookware Set',          149.00,  12, 3, '2026-02-05'),
('BK-001', 'SQL for Beginners',      24.90, 100, 4, '2026-02-10'),
('BK-002', 'Clean Code',             34.50,  70, 4, '2026-02-10'),
('SP-001', 'Yoga Mat',               19.99,  90, 5, '2026-03-01'),
('SP-002', 'Dumbbell Set 10kg',      59.00,  15, 5, '2026-03-01');

INSERT INTO Orders (customer_id, order_date, status, shipping_address) VALUES
(1, '2026-09-02 10:15', 'Delivered', N'Gedimino pr. 1, Vilnius'),
(2, '2026-09-05 13:40', 'Delivered', N'Ul. Marszałkowska 10, Warsaw'),
(1, '2026-09-18 19:05', 'Delivered', N'Gedimino pr. 1, Vilnius'),
(3, '2026-10-01 08:50', 'Shipped',   N'Hauptstrasse 5, Berlin'),
(4, '2026-10-07 21:30', 'Paid',      N'Saulėtekio al. 11, Vilnius'),
(5, '2026-10-15 15:20', 'Paid',      N'Savanorių pr. 20, Kaunas'),
(2, '2026-10-29 11:00', 'Pending',   N'Ul. Marszałkowska 10, Warsaw'),
(6, '2026-11-03 17:45', 'Pending',   N'Taikos pr. 3, Klaipėda'),
(5, '2026-11-20 09:30', 'Pending',   N'Savanorių pr. 20, Kaunas'),
(3, '2026-11-25 14:10', 'Cancelled', N'Hauptstrasse 5, Berlin');

-- OrderItems: the many-to-many link between Orders and Products
INSERT INTO OrderItems (order_id, product_id, quantity, unit_price) VALUES
(1, 1, 1, 599.99), (1, 2, 1,  89.99),
(2, 4, 2,  49.99), (2, 6, 1,  79.90), (2, 11, 1, 19.99),
(3, 9, 1,  24.90), (3, 10, 1, 34.50),
(4, 3, 1, 1199.00), (4, 2, 2, 89.99),
(5, 7, 1,  69.99), (5, 8, 1, 149.00),
(6, 12, 2, 59.00), (6, 11, 2, 19.99), (6, 6, 1, 79.90),
(7, 5, 1, 129.50), (7, 9, 2, 24.90),
(8, 1, 1, 599.99), (8, 5, 1, 129.50), (8, 10, 1, 34.50),
(9, 4, 3,  49.99),
(10, 3, 1, 1199.00), (10, 7, 1, 69.99);

-- A few old price changes, so that the log table also has sample data
INSERT INTO ProductPriceLog (product_id, old_price, new_price, changed_at, changed_by) VALUES
(1, 649.99, 599.99, '2026-06-01 09:00', 'admin'),
(3, 1299.00, 1199.00, '2026-06-01 09:05', 'admin'),
(7, 74.99, 69.99, '2026-07-15 12:30', 'admin');
GO

-- Check how many rows each table has now
SELECT 'Categories' AS table_name, COUNT(*) AS row_count FROM Categories
UNION ALL SELECT 'Customers',       COUNT(*) FROM Customers
UNION ALL SELECT 'Products',        COUNT(*) FROM Products
UNION ALL SELECT 'Orders',          COUNT(*) FROM Orders
UNION ALL SELECT 'OrderItems',      COUNT(*) FROM OrderItems
UNION ALL SELECT 'ProductPriceLog', COUNT(*) FROM ProductPriceLog;
GO

/* =====================================================================
   PART B. UPDATE: change specific fields of existing rows
   UPDATE table SET column = new value WHERE condition
   ALWAYS write a WHERE, otherwise EVERY row is changed.
   ===================================================================== */

-- B1. Change ONE field of ONE row: Lukas gave us his phone number
UPDATE Customers
SET phone = '+4915112345678'
WHERE customer_id = 3;

-- B2. Change one field of SEVERAL rows: 10% discount on all books
UPDATE Products
SET price = ROUND(price * 0.90, 2)
WHERE category_id = (SELECT category_id FROM Categories WHERE name = 'Books');

-- B3. Change TWO fields at once: new stock and price for the laptop
UPDATE Products
SET stock = stock + 5,
    price = 1149.00
WHERE sku = 'EL-003';

-- B4. Order 4 has arrived: status moves from 'Shipped' to 'Delivered'
UPDATE Orders
SET status = 'Delivered'
WHERE order_id = 4 AND status = 'Shipped';
GO

-- Show the changed rows
SELECT customer_id, first_name, phone FROM Customers WHERE customer_id = 3;
SELECT product_id, sku, name, price, stock FROM Products WHERE category_id = 4 OR sku = 'EL-003';
SELECT order_id, status FROM Orders WHERE order_id = 4;
GO

/* =====================================================================
   PART C. DELETE: remove specific rows (conditional delete)
   DELETE FROM table WHERE condition
   ===================================================================== */

-- C1. Delete all cancelled orders.
--     Because of ON DELETE CASCADE, the items of these orders
--     (rows in OrderItems) are deleted automatically.
SELECT COUNT(*) AS items_before FROM OrderItems;

DELETE FROM Orders
WHERE status = 'Cancelled';

SELECT COUNT(*) AS items_after FROM OrderItems;   -- 2 rows fewer

-- C2. Delete inactive customers who never placed an order.
--     (A customer WITH orders can not be deleted: the foreign key
--      in Orders would block it, which protects our data.)
DELETE FROM Customers
WHERE is_active = 0
  AND customer_id NOT IN (SELECT customer_id FROM Orders);

SELECT customer_id, first_name, last_name, is_active FROM Customers;
GO

/* =====================================================================
   PART D. TRUNCATE: remove ALL rows from a table
   TRUNCATE TABLE is faster than DELETE without WHERE:
     - it can not have a WHERE (always empties the whole table),
     - it resets IDENTITY back to the start (next id = 1 again),
     - it does not fire DELETE triggers,
     - it is not allowed on a table that another table's FOREIGN KEY
       points to (e.g. Products). ProductPriceLog is not referenced by
       anyone, so it can be truncated.
   We clear the old sample history; from now on the trigger (file 05)
   writes fresh rows into it.
   ===================================================================== */
SELECT COUNT(*) AS log_rows_before FROM ProductPriceLog;

TRUNCATE TABLE ProductPriceLog;

SELECT COUNT(*) AS log_rows_after FROM ProductPriceLog;   -- 0
GO
