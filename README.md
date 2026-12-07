# OnlineStore: Database Project

Individual work (Part 1), subject **Databases**, VGTU.
Author: **Faizan Khan** · Professor: Alevtina Gourinovitch · Vilnius, 2026

A relational database for a small online shop, built in **Microsoft SQL Server 2022** (T-SQL).
Customers place orders, every order contains one or more products, and every product belongs to a category.
A trigger keeps a history of all price changes.

![Schema](diagram/schema.png)

## Tables

| Table | Purpose |
|---|---|
| `Categories` | product categories |
| `Products` | products of the shop (FK to Categories) |
| `Customers` | registered customers |
| `Orders` | orders of customers (FK to Customers) |
| `OrderItems` | **junction table** for the many-to-many relationship Orders and Products |
| `ProductPriceLog` | price change history, filled by a trigger |

## Files

| File | Contents |
|---|---|
| `sql/01_database_design.sql` | database, tables, primary keys (IDENTITY), foreign keys, CHECK rules, unique and non-unique indexes |
| `sql/02_data_manipulation.sql` | multi-row INSERT, UPDATE, conditional DELETE, TRUNCATE |
| `sql/03_queries.sql` | COUNT, SUM, AVG, MIN, MAX, GROUP BY, HAVING, ORDER BY ASC/DESC, pagination (OFFSET/FETCH, TOP) |
| `sql/04_joins_and_view.sql` | INNER, LEFT, RIGHT JOIN on two and three tables, view `vw_OrderDetails` |
| `sql/05_procedures_functions_triggers.sql` | function `fn_OrderTotal`, procedure `usp_GetCustomerOrders`, trigger `trg_Products_PriceChange`, manual transaction (COMMIT and ROLLBACK) |
| `OnlineStore_full_script.sql` | all five files in one script |
| `diagram/schema.png` | schema diagram |
| `report/Database_Project_Report_Faizan_Khan.pdf` | full report with explanations |

## How to run

1. Start SQL Server 2022 (for example in Docker).
2. Open the files in VS Code with the **SQL Server (mssql)** extension, or in SSMS / Azure Data Studio.
3. Run `sql/01` to `sql/05` in order, or run `OnlineStore_full_script.sql` once.

The scripts can be run many times: file 01 drops and recreates the `OnlineStore` database.
One call in file 05 fails **on purpose** (`EXEC usp_GetCustomerOrders @CustomerId = 999` gives error 50001)
to show that the procedure refuses a customer that does not exist. The script continues after it.
