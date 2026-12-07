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
