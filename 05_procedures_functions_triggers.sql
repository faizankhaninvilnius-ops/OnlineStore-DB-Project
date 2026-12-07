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
