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
