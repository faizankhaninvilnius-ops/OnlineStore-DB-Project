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
