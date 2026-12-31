-- Run in Synapse Studio, connected to the dedicated SQL pool dwday12.
-- Run ONE step at a time: select the step, then click Run.

-- STEP 1. Helper table with the numbers 1 to 10000
CREATE TABLE dbo.Numbers WITH (DISTRIBUTION = ROUND_ROBIN, HEAP) AS
SELECT CAST(a.d + 10 * b.d + 100 * c.d + 1000 * e.d + 1 AS int) AS n
FROM (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) a
CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b
CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) c
CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) e;

-- STEP 2. Tables that use Synapse-only options and old data types
CREATE TABLE dbo.DimStore (StoreKey int NOT NULL, StoreName nvarchar(50) NOT NULL, City nvarchar(50) NOT NULL)
WITH (DISTRIBUTION = REPLICATE, CLUSTERED COLUMNSTORE INDEX);
CREATE TABLE dbo.DimProduct (ProductKey int NOT NULL, ProductName nvarchar(100) NOT NULL, Category nvarchar(50) NOT NULL, ListPrice money NOT NULL)
WITH (DISTRIBUTION = REPLICATE, CLUSTERED COLUMNSTORE INDEX);
CREATE TABLE dbo.FactSales (OrderId int NOT NULL, OrderDate datetime NOT NULL, StoreKey int NOT NULL, ProductKey int NOT NULL,
    Quantity tinyint NOT NULL, UnitPrice money NOT NULL, Amount money NOT NULL)
WITH (DISTRIBUTION = HASH(OrderId), CLUSTERED COLUMNSTORE INDEX);

-- STEP 3. Fill the tables
INSERT INTO dbo.DimStore
SELECT n, 'Store ' + CAST(n AS varchar(10)), CASE n WHEN 1 THEN 'Bengaluru' WHEN 2 THEN 'Mumbai' WHEN 3 THEN 'Chennai' WHEN 4 THEN 'Delhi' ELSE 'Hyderabad' END
FROM dbo.Numbers WHERE n <= 5;
INSERT INTO dbo.DimProduct
SELECT n, 'Product ' + CAST(n AS varchar(10)), CASE n % 4 WHEN 0 THEN 'Electronics' WHEN 1 THEN 'Fashion' WHEN 2 THEN 'Grocery' ELSE 'Home' END, CAST(50.25 + n * 10 AS money)
FROM dbo.Numbers WHERE n <= 20;
INSERT INTO dbo.FactSales
SELECT n, DATEADD(DAY, n % 365, CAST('2026-01-01' AS datetime)), n % 5 + 1, n % 20 + 1, CAST(n % 7 + 1 AS tinyint),
       CAST(50.25 + (n % 20 + 1) * 10 AS money), CAST((n % 7 + 1) * (50.25 + (n % 20 + 1) * 10) AS money)
FROM dbo.Numbers;

-- STEP 4. A view
CREATE VIEW dbo.vw_SalesByStore AS
SELECT s.StoreName, COUNT(*) AS Orders, SUM(f.Amount) AS TotalAmount
FROM dbo.FactSales f JOIN dbo.DimStore s ON s.StoreKey = f.StoreKey
GROUP BY s.StoreName;

-- STEP 5. A stored procedure
CREATE PROCEDURE dbo.usp_StoreSales @StoreKey int AS
BEGIN
    SELECT p.Category, SUM(f.Amount) AS TotalAmount
    FROM dbo.FactSales f JOIN dbo.DimProduct p ON p.ProductKey = f.ProductKey
    WHERE f.StoreKey = @StoreKey
    GROUP BY p.Category;
END;

-- STEP 6. A materialized view. Fabric does not support it, so we must fix it later.
CREATE MATERIALIZED VIEW dbo.mv_SalesByProduct WITH (DISTRIBUTION = HASH(ProductKey)) AS
SELECT ProductKey, COUNT_BIG(*) AS Orders, SUM(Amount) AS TotalAmount
FROM dbo.FactSales GROUP BY ProductKey;
