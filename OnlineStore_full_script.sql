/* OnlineStore: ALL FIVE FILES IN ONE SCRIPT (01 to 05). Run this file to build and demo everything at once. */

-- ======================= 01_database_design.sql =======================
/* =====================================================================
   DATABASE PROJECT: "OnlineStore"
   File 01 of 05: DATABASE DESIGN (database, tables, keys, indexes)
   Author: Faizan Khan
   Dialect: Microsoft SQL Server 2022 (T-SQL)

   The business: a small online shop.
     - Customers place Orders.
     - Each Order contains one or more Products.
     - Each Product belongs to one Category.
     - Every price change of a product is written to ProductPriceLog.

   Relationships:
     Categories 1 ---- * Products        (one-to-many)
     Customers  1 ---- * Orders          (one-to-many)
     Orders     * ---- * Products        (MANY-TO-MANY, through the
                                          junction table OrderItems)

   The script can be run many times: it deletes the old database
   first and builds everything again from zero.
   ===================================================================== */

/* ---------------------------------------------------------------------
   1. CREATE THE DATABASE
   We switch to "master" first, because you cannot drop a database
   while you are using it. SINGLE_USER ... ROLLBACK IMMEDIATE closes
   any other open connection to it, so the DROP does not fail.
   --------------------------------------------------------------------- */
USE master;
GO

IF DB_ID('OnlineStore') IS NOT NULL
BEGIN
    ALTER DATABASE OnlineStore SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE OnlineStore;
END
GO

CREATE DATABASE OnlineStore;
GO

USE OnlineStore;
GO

/* ---------------------------------------------------------------------
   2. TABLE: Categories
   PRIMARY KEY  = the column that identifies each row; it must be
                  unique and can never be NULL.
   IDENTITY(1,1) = auto-increment: SQL Server gives 1, 2, 3, ...
                  by itself, we never type the id.
   --------------------------------------------------------------------- */
CREATE TABLE Categories (
    category_id   INT IDENTITY(1,1) CONSTRAINT PK_Categories PRIMARY KEY,
    name          NVARCHAR(50)  NOT NULL,
    description   NVARCHAR(255) NULL
);

/* ---------------------------------------------------------------------
   3. TABLE: Customers
   UNIQUE on email: two customers can not register with the same email.
   BIT = true/false (1/0). DATE = only a day. DATETIME = day + time.
   DEFAULT = the value used when the INSERT does not give one.
   --------------------------------------------------------------------- */
CREATE TABLE Customers (
    customer_id   INT IDENTITY(1,1) CONSTRAINT PK_Customers PRIMARY KEY,
    first_name    NVARCHAR(50)  NOT NULL,
    last_name     NVARCHAR(50)  NOT NULL,
    email         VARCHAR(100)  NOT NULL,
    phone         VARCHAR(20)   NULL,
    birth_date    DATE          NULL,
    is_active     BIT           NOT NULL DEFAULT 1,
    registered_at DATETIME      NOT NULL DEFAULT GETDATE()
);

/* ---------------------------------------------------------------------
   4. TABLE: Products
   FOREIGN KEY category_id -> Categories(category_id):
     a product can only point to a category that really exists.
   DECIMAL(10,2) = exact money type: 10 digits, 2 after the point.
   CHECK = a rule every row must follow (no negative price or stock).
   --------------------------------------------------------------------- */
CREATE TABLE Products (
    product_id    INT IDENTITY(1,1) CONSTRAINT PK_Products PRIMARY KEY,
    sku           VARCHAR(20)    NOT NULL,          -- shop's product code
    name          NVARCHAR(100)  NOT NULL,
    price         DECIMAL(10,2)  NOT NULL CONSTRAINT CK_Products_price CHECK (price >= 0),
    stock         INT            NOT NULL DEFAULT 0 CONSTRAINT CK_Products_stock CHECK (stock >= 0),
    category_id   INT            NOT NULL,
    created_at    DATETIME       NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_Products_Categories
        FOREIGN KEY (category_id) REFERENCES Categories(category_id)
);

/* ---------------------------------------------------------------------
   5. TABLE: Orders
   FOREIGN KEY customer_id -> Customers(customer_id).
   The status may only be one of five words (CHECK ... IN).
   --------------------------------------------------------------------- */
CREATE TABLE Orders (
    order_id         INT IDENTITY(1,1) CONSTRAINT PK_Orders PRIMARY KEY,
    customer_id      INT           NOT NULL,
    order_date       DATETIME      NOT NULL DEFAULT GETDATE(),
    status           VARCHAR(20)   NOT NULL DEFAULT 'Pending'
        CONSTRAINT CK_Orders_status CHECK (status IN ('Pending', 'Paid', 'Shipped', 'Delivered', 'Cancelled')),
    shipping_address NVARCHAR(200) NOT NULL,
    CONSTRAINT FK_Orders_Customers
        FOREIGN KEY (customer_id) REFERENCES Customers(customer_id)
);

/* ---------------------------------------------------------------------
   6. TABLE: OrderItems  <-- JUNCTION TABLE (many-to-many)
   One order can contain many products, and one product can be in many
   orders. A relational table can not store "a list" in one cell, so we
   put one row per (order, product) pair in this middle table.
   It has two foreign keys: one to Orders and one to Products.
   unit_price is copied at the moment of buying, so later price changes
   do not change old orders.
   ON DELETE CASCADE: if an order is deleted, its items are deleted too.
   --------------------------------------------------------------------- */
CREATE TABLE OrderItems (
    order_item_id INT IDENTITY(1,1) CONSTRAINT PK_OrderItems PRIMARY KEY,
    order_id      INT           NOT NULL,
    product_id    INT           NOT NULL,
    quantity      INT           NOT NULL CONSTRAINT CK_OrderItems_quantity CHECK (quantity > 0),
    unit_price    DECIMAL(10,2) NOT NULL CONSTRAINT CK_OrderItems_unit_price CHECK (unit_price >= 0),
    CONSTRAINT FK_OrderItems_Orders
        FOREIGN KEY (order_id) REFERENCES Orders(order_id) ON DELETE CASCADE,
    CONSTRAINT FK_OrderItems_Products
        FOREIGN KEY (product_id) REFERENCES Products(product_id)
);

/* ---------------------------------------------------------------------
   7. TABLE: ProductPriceLog
   History of price changes. The trigger in file 05 fills it
   automatically every time a product's price is updated.
   --------------------------------------------------------------------- */
CREATE TABLE ProductPriceLog (
    log_id      INT IDENTITY(1,1) CONSTRAINT PK_ProductPriceLog PRIMARY KEY,
    product_id  INT           NOT NULL,
    old_price   DECIMAL(10,2) NOT NULL,
    new_price   DECIMAL(10,2) NOT NULL,
    changed_at  DATETIME      NOT NULL DEFAULT GETDATE(),
    changed_by  NVARCHAR(128) NOT NULL DEFAULT SUSER_SNAME(),  -- login name
    CONSTRAINT FK_ProductPriceLog_Products
        FOREIGN KEY (product_id) REFERENCES Products(product_id)
);
GO

/* ---------------------------------------------------------------------
   8. INDEXES
   An index works like the index at the back of a book: SQL Server
   finds the rows quickly without reading the whole table.
   (Every PRIMARY KEY already gets an index automatically.)

   UNIQUE index     = fast search AND no duplicate values allowed.
   NON-UNIQUE index = only fast search; duplicates are fine.
   --------------------------------------------------------------------- */

-- UNIQUE indexes: the value must be different in every row
CREATE UNIQUE INDEX UX_Customers_email   ON Customers(email);
CREATE UNIQUE INDEX UX_Products_sku      ON Products(sku);
CREATE UNIQUE INDEX UX_Categories_name   ON Categories(name);
-- the same product may appear only once in one order
CREATE UNIQUE INDEX UX_OrderItems_order_product ON OrderItems(order_id, product_id);

-- NON-UNIQUE indexes: speed up the JOINs and WHERE filters we use often
CREATE INDEX IX_Products_category_id  ON Products(category_id);
CREATE INDEX IX_Orders_customer_id    ON Orders(customer_id);
CREATE INDEX IX_Orders_order_date     ON Orders(order_date);
CREATE INDEX IX_OrderItems_product_id ON OrderItems(product_id);
CREATE INDEX IX_Customers_last_name   ON Customers(last_name);
GO

/* ---------------------------------------------------------------------
   9. CHECK: list all tables and all indexes we created
   --------------------------------------------------------------------- */
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

SELECT t.name AS table_name,
       i.name AS index_name,
       i.type_desc,
       i.is_unique,
       i.is_primary_key
FROM sys.indexes i
JOIN sys.tables  t ON t.object_id = i.object_id
WHERE i.name IS NOT NULL
ORDER BY t.name, i.is_primary_key DESC, i.name;
GO

GO

-- ======================= 02_data_manipulation.sql =======================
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

GO

-- ======================= 03_queries.sql =======================
/* =====================================================================
   DATABASE PROJECT: "OnlineStore"
   File 03 of 05: DATA RETRIEVAL (aggregates, GROUP BY, ORDER BY, paging)
   Run files 01 and 02 first.

   Aggregate functions used: COUNT, SUM, AVG, MIN, MAX
   They take many rows and return ONE value (per group).
   GROUP BY makes one group per distinct value of the column(s),
   and the aggregate is calculated for every group separately.
   ===================================================================== */
USE OnlineStore;
GO

/* ---------------------------------------------------------------------
   Q1. Statistics per category  (COUNT, AVG, MIN, MAX, SUM + GROUP BY)
   Sorted by average price from the highest to the lowest: DESC.
   --------------------------------------------------------------------- */
SELECT category_id,
       COUNT(*)              AS products_count,
       AVG(price)            AS average_price,
       MIN(price)            AS cheapest,
       MAX(price)            AS most_expensive,
       SUM(stock)            AS items_in_stock
FROM Products
GROUP BY category_id
ORDER BY average_price DESC;

/* ---------------------------------------------------------------------
   Q2. Number of orders in each status  (COUNT + GROUP BY)
   Sorted alphabetically by status: ASC (A to Z).
   --------------------------------------------------------------------- */
SELECT status,
       COUNT(*) AS orders_count
FROM Orders
GROUP BY status
ORDER BY status ASC;

/* ---------------------------------------------------------------------
   Q3. Best-selling products  (SUM + GROUP BY + HAVING + 2-column ORDER BY)
   HAVING filters GROUPS (after grouping); WHERE filters ROWS (before).
   Here: only products sold 2 or more times.
   Sorted by quantity DESC, and if two are equal, by product_id ASC.
   --------------------------------------------------------------------- */
SELECT product_id,
       SUM(quantity)              AS units_sold,
       SUM(quantity * unit_price) AS revenue
FROM OrderItems
GROUP BY product_id
HAVING SUM(quantity) >= 2
ORDER BY units_sold DESC, product_id ASC;

/* ---------------------------------------------------------------------
   Q4. Money spent per customer and month  (GROUP BY on TWO columns)
   --------------------------------------------------------------------- */
SELECT o.customer_id,
       MONTH(o.order_date)              AS order_month,
       COUNT(DISTINCT o.order_id)       AS orders_count,
       SUM(oi.quantity * oi.unit_price) AS total_spent
FROM Orders o
JOIN OrderItems oi ON oi.order_id = o.order_id
GROUP BY o.customer_id, MONTH(o.order_date)
ORDER BY o.customer_id ASC, order_month ASC;
GO

/* =====================================================================
   PAGINATION: show the data page by page (like pages of a web shop)
   OFFSET n ROWS          = skip the first n rows
   FETCH NEXT m ROWS ONLY = then return m rows
   ORDER BY is REQUIRED with OFFSET/FETCH, so every page is stable.
   Formula: OFFSET = (page_number - 1) * page_size
   ===================================================================== */

-- Q5. Products sorted by price, cheapest first, 5 per page: PAGE 1
SELECT product_id, name, price
FROM Products
ORDER BY price ASC
OFFSET 0 ROWS FETCH NEXT 5 ROWS ONLY;

-- Q6. The same list: PAGE 2 (skip 5, take the next 5)
SELECT product_id, name, price
FROM Products
ORDER BY price ASC
OFFSET 5 ROWS FETCH NEXT 5 ROWS ONLY;

-- Q7. Page with variables, as an application would send it
DECLARE @PageNumber INT = 3,
        @PageSize   INT = 5;

SELECT product_id, name, price
FROM Products
ORDER BY price ASC
OFFSET (@PageNumber - 1) * @PageSize ROWS
FETCH NEXT @PageSize ROWS ONLY;

-- Q8. TOP: only the 3 most expensive products (a simple "first page")
SELECT TOP 3 product_id, name, price
FROM Products
ORDER BY price DESC;
GO

GO

-- ======================= 04_joins_and_view.sql =======================
/* =====================================================================
   DATABASE PROJECT: "OnlineStore"
   File 04 of 05: TABLE JOINS and a VIEW
   Run files 01, 02 and 03 first.

   A JOIN puts rows of two tables side by side, matching them with
   the ON condition (usually foreign key = primary key).
     INNER JOIN : only rows that have a match in BOTH tables
     LEFT JOIN  : ALL rows of the left table + matches (or NULL)
     RIGHT JOIN : ALL rows of the right table + matches (or NULL)
   The short names (p, c, o, oi) are aliases, to write less.
   ===================================================================== */
USE OnlineStore;
GO

/* =====================================================================
   JOINS OF TWO TABLES
   ===================================================================== */

-- J1. INNER JOIN: every product with the NAME of its category
--     (Products.category_id is the FK, Categories.category_id the PK)
SELECT p.product_id,
       p.name  AS product,
       c.name  AS category,
       p.price
FROM Products p
INNER JOIN Categories c ON p.category_id = c.category_id
ORDER BY c.name ASC, p.price DESC;

-- J2. LEFT JOIN: ALL customers and how many orders each one has.
--     Marco (customer 7) has no orders: he still appears, with 0.
--     With INNER JOIN he would disappear.
SELECT cu.customer_id,
       cu.first_name + ' ' + cu.last_name AS customer,
       COUNT(o.order_id)                  AS orders_count
FROM Customers cu
LEFT JOIN Orders o ON o.customer_id = cu.customer_id
GROUP BY cu.customer_id, cu.first_name, cu.last_name
ORDER BY orders_count DESC, cu.customer_id ASC;

-- J3. LEFT JOIN + IS NULL: find customers who NEVER ordered
SELECT cu.customer_id, cu.first_name, cu.last_name, cu.email
FROM Customers cu
LEFT JOIN Orders o ON o.customer_id = cu.customer_id
WHERE o.order_id IS NULL;

-- J4. RIGHT JOIN: ALL categories, also those with no products.
--     'Toys' has no products, so its product columns are NULL.
SELECT c.name AS category,
       p.name AS product
FROM Products p
RIGHT JOIN Categories c ON p.category_id = c.category_id
ORDER BY c.name, p.name;
GO

/* =====================================================================
   JOINS OF THREE TABLES
   We follow the foreign keys step by step:
   Customers -> Orders -> OrderItems -> Products
   ===================================================================== */

-- J5. Customers + Orders + OrderItems: total value of every order
SELECT o.order_id,
       cu.first_name + ' ' + cu.last_name AS customer,
       o.order_date,
       o.status,
       SUM(oi.quantity * oi.unit_price)   AS order_total
FROM Customers cu
INNER JOIN Orders     o  ON o.customer_id = cu.customer_id
INNER JOIN OrderItems oi ON oi.order_id   = o.order_id
GROUP BY o.order_id, cu.first_name, cu.last_name, o.order_date, o.status
ORDER BY order_total DESC;

-- J6. Orders + OrderItems + Products: what was bought in each order
--     (this is the many-to-many relationship in action)
SELECT o.order_id,
       p.name                     AS product,
       oi.quantity,
       oi.unit_price,
       oi.quantity * oi.unit_price AS line_total
FROM Orders o
INNER JOIN OrderItems oi ON oi.order_id   = o.order_id
INNER JOIN Products   p  ON p.product_id  = oi.product_id
ORDER BY o.order_id, p.name;

-- J7. Categories + Products + OrderItems: revenue per category.
--     LEFT JOINs keep categories with no sales (they show 0).
SELECT c.name                                       AS category,
       COUNT(oi.order_item_id)                      AS lines_sold,
       ISNULL(SUM(oi.quantity * oi.unit_price), 0)  AS revenue
FROM Categories c
LEFT JOIN Products   p  ON p.category_id = c.category_id
LEFT JOIN OrderItems oi ON oi.product_id = p.product_id
GROUP BY c.name
ORDER BY revenue DESC;
GO

/* =====================================================================
   VIEW: a saved SELECT that we can use like a table.
   It stores the QUERY, not a copy of the data, so it always shows
   the current data. Good for hiding a long JOIN behind a short name.
   vw_OrderDetails combines 3 tables: Orders, OrderItems and Products.
   ===================================================================== */
DROP VIEW IF EXISTS vw_OrderDetails;
GO

CREATE VIEW vw_OrderDetails AS
SELECT o.order_id,
       o.customer_id,
       o.order_date,
       o.status,
       p.product_id,
       p.name                      AS product_name,
       oi.quantity,
       oi.unit_price,
       oi.quantity * oi.unit_price AS line_total
FROM Orders o
INNER JOIN OrderItems oi ON oi.order_id  = o.order_id
INNER JOIN Products   p  ON p.product_id = oi.product_id;
GO

-- Use the view like a normal table
SELECT * FROM vw_OrderDetails
ORDER BY order_id, product_name;

-- The view can be filtered and grouped too: total of every order
SELECT order_id,
       SUM(line_total) AS order_total
FROM vw_OrderDetails
GROUP BY order_id
ORDER BY order_total DESC;
GO

GO

-- ======================= 05_procedures_functions_triggers.sql =======================
/* =====================================================================
   DATABASE PROJECT: "OnlineStore"
   File 05 of 05: FUNCTION, STORED PROCEDURE, TRIGGER, MANUAL TRANSACTION
   Run files 01 to 04 first.
   ===================================================================== */
USE OnlineStore;
GO

DROP TRIGGER   IF EXISTS trg_Products_PriceChange;
DROP PROCEDURE IF EXISTS usp_GetCustomerOrders;
DROP FUNCTION  IF EXISTS fn_OrderTotal;
GO

/* =====================================================================
   1. FUNCTION (scalar function)
   A function takes parameters and RETURNS a value. It can be used
   inside a SELECT, like the built-in functions (UPPER, ROUND ...).
   A function can only read data, it can not change tables.

   fn_OrderTotal(@OrderId) = the total money of one order
                            = SUM(quantity * unit_price) of its items.
   ===================================================================== */
CREATE FUNCTION fn_OrderTotal (@OrderId INT)
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @Total DECIMAL(10,2);

    SELECT @Total = SUM(quantity * unit_price)
    FROM OrderItems
    WHERE order_id = @OrderId;

    RETURN ISNULL(@Total, 0);   -- an order with no items costs 0, not NULL
END;
GO

-- Use the function inside a SELECT
SELECT order_id,
       status,
       dbo.fn_OrderTotal(order_id) AS order_total
FROM Orders
ORDER BY order_id;
GO

/* =====================================================================
   2. STORED PROCEDURE
   A saved block of SQL with a name and parameters. We run it with
   EXEC. It may contain many statements, IF checks, and may change
   data. Advantages: reusable, the app sends only the name + values,
   and it is safer (parameters protect against SQL injection).

   usp_GetCustomerOrders @CustomerId = order history of one customer.
   If the customer does not exist, it stops with an error (THROW).
   ===================================================================== */
CREATE PROCEDURE usp_GetCustomerOrders
    @CustomerId INT
AS
BEGIN
    SET NOCOUNT ON;   -- do not print "(n rows affected)" messages

    IF NOT EXISTS (SELECT 1 FROM Customers WHERE customer_id = @CustomerId)
    BEGIN
        THROW 50001, 'Customer not found.', 1;
    END

    SELECT cu.first_name + ' ' + cu.last_name AS customer,
           o.order_id,
           o.order_date,
           o.status,
           dbo.fn_OrderTotal(o.order_id)       AS order_total   -- uses our function
    FROM Customers cu
    INNER JOIN Orders o ON o.customer_id = cu.customer_id
    WHERE cu.customer_id = @CustomerId
    ORDER BY o.order_date DESC;
END;
GO

-- Run the procedure
EXEC usp_GetCustomerOrders @CustomerId = 1;
EXEC usp_GetCustomerOrders @CustomerId = 2;
GO

-- Expected error: customer 999 does not exist (error 50001).
-- The script continues with the next batch after the GO.
EXEC usp_GetCustomerOrders @CustomerId = 999;
GO

/* =====================================================================
   3. TRIGGER
   A trigger runs AUTOMATICALLY when something happens to a table
   (INSERT, UPDATE or DELETE). Nobody calls it with EXEC.
   Inside the trigger SQL Server gives two temporary tables:
     deleted  = the rows BEFORE the update (old values)
     inserted = the rows AFTER the update  (new values)

   trg_Products_PriceChange: AFTER every UPDATE on Products, if the
   price really changed, write old and new price to ProductPriceLog.
   It works for many rows at once, because it uses INSERT ... SELECT.
   ===================================================================== */
CREATE TRIGGER trg_Products_PriceChange
ON Products
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO ProductPriceLog (product_id, old_price, new_price)
    SELECT d.product_id,
           d.price,          -- old price
           i.price           -- new price
    FROM inserted i
    INNER JOIN deleted d ON d.product_id = i.product_id
    WHERE i.price <> d.price;    -- only when the price changed
END;
GO

-- Test 1: change the price of ONE product -> 1 log row
UPDATE Products SET price = 549.99 WHERE sku = 'EL-001';

-- Test 2: 5% price increase for all Sports products -> 2 log rows
UPDATE Products SET price = ROUND(price * 1.05, 2) WHERE category_id = 5;

-- Test 3: change ONLY the stock, not the price -> NO log row
UPDATE Products SET stock = stock + 10 WHERE sku = 'BK-001';

SELECT l.log_id, l.product_id, p.name, l.old_price, l.new_price, l.changed_at, l.changed_by
FROM ProductPriceLog l
INNER JOIN Products p ON p.product_id = l.product_id
ORDER BY l.log_id;
GO

/* =====================================================================
   4. MANUAL TRANSACTION
   A transaction groups several statements into ONE unit of work:
   either ALL of them succeed (COMMIT), or NONE of them stays
   (ROLLBACK). "All or nothing" (the A = Atomicity of ACID).

   Placing an order needs 3 steps:
     1) insert the order, 2) insert its items, 3) lower the stock.
   If step 3 fails (not enough stock), steps 1 and 2 must be undone,
   otherwise we would have an order for goods we do not have.

   BEGIN TRY / BEGIN CATCH: if any statement in TRY fails, SQL Server
   jumps to CATCH, and there we ROLLBACK.
   ===================================================================== */

-- 4a. SUCCESSFUL transaction: Emma buys 1 Coffee Maker and 2 Yoga Mats
SELECT product_id, name, stock FROM Products WHERE product_id IN (7, 11);   -- before

BEGIN TRY
    BEGIN TRANSACTION;

        DECLARE @NewOrderId INT;

        INSERT INTO Orders (customer_id, order_date, status, shipping_address)
        VALUES (4, GETDATE(), 'Paid', N'Saulėtekio al. 11, Vilnius');

        SET @NewOrderId = SCOPE_IDENTITY();   -- id of the order we just made

        INSERT INTO OrderItems (order_id, product_id, quantity, unit_price)
        SELECT @NewOrderId, product_id, 1, price FROM Products WHERE product_id = 7
        UNION ALL
        SELECT @NewOrderId, product_id, 2, price FROM Products WHERE product_id = 11;

        UPDATE Products SET stock = stock - 1 WHERE product_id = 7;
        UPDATE Products SET stock = stock - 2 WHERE product_id = 11;

    COMMIT TRANSACTION;                         -- save everything
    SELECT 'COMMITTED' AS result, @NewOrderId AS new_order_id;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;    -- undo everything
    SELECT 'ROLLED BACK' AS result, ERROR_MESSAGE() AS error_message;
END CATCH;

SELECT product_id, name, stock FROM Products WHERE product_id IN (7, 11);   -- after: lower
SELECT * FROM vw_OrderDetails WHERE order_id = (SELECT MAX(order_id) FROM Orders);
GO

-- 4b. FAILED transaction: Ali tries to buy 100 laptops, but only 15
--     are in stock. The stock UPDATE breaks CHECK (stock >= 0), we jump
--     to CATCH and ROLLBACK: the order and its item are removed again.
SELECT COUNT(*) AS orders_before FROM Orders;
SELECT product_id, name, stock FROM Products WHERE product_id = 3;

BEGIN TRY
    BEGIN TRANSACTION;

        DECLARE @NewOrderId INT;

        INSERT INTO Orders (customer_id, order_date, status, shipping_address)
        VALUES (5, GETDATE(), 'Paid', N'Savanorių pr. 20, Kaunas');

        SET @NewOrderId = SCOPE_IDENTITY();

        INSERT INTO OrderItems (order_id, product_id, quantity, unit_price)
        SELECT @NewOrderId, product_id, 100, price FROM Products WHERE product_id = 3;

        UPDATE Products SET stock = stock - 100 WHERE product_id = 3;   -- fails here

    COMMIT TRANSACTION;
    SELECT 'COMMITTED' AS result, @NewOrderId AS new_order_id;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    SELECT 'ROLLED BACK' AS result, ERROR_MESSAGE() AS error_message;
END CATCH;

-- Nothing changed: same number of orders, same stock
SELECT COUNT(*) AS orders_after FROM Orders;
SELECT product_id, name, stock FROM Products WHERE product_id = 3;
GO

GO
