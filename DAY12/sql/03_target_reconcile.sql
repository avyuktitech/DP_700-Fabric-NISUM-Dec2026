-- Run in the TARGET (Fabric warehouse WH_Day12). Run ONE step at a time.

-- STEP 1. The same metrics, calculated on the migrated tables
CREATE OR ALTER VIEW dbo.vw_recon_target AS
SELECT CAST('DimStore' AS varchar(50)) AS table_name, CAST('row_count' AS varchar(50)) AS metric, CAST(COUNT_BIG(*) AS decimal(38,4)) AS metric_value FROM dbo.DimStore
UNION ALL SELECT CAST('DimProduct' AS varchar(50)) AS table_name, CAST('row_count' AS varchar(50)) AS metric, CAST(COUNT_BIG(*) AS decimal(38,4)) AS metric_value FROM dbo.DimProduct
UNION ALL SELECT CAST('DimProduct' AS varchar(50)) AS table_name, CAST('sum_ListPrice' AS varchar(50)) AS metric, CAST(SUM(ListPrice) AS decimal(38,4)) AS metric_value FROM dbo.DimProduct
UNION ALL SELECT CAST('FactSales' AS varchar(50)) AS table_name, CAST('row_count' AS varchar(50)) AS metric, CAST(COUNT_BIG(*) AS decimal(38,4)) AS metric_value FROM dbo.FactSales
UNION ALL SELECT CAST('FactSales' AS varchar(50)) AS table_name, CAST('sum_Amount' AS varchar(50)) AS metric, CAST(SUM(Amount) AS decimal(38,4)) AS metric_value FROM dbo.FactSales
UNION ALL SELECT CAST('FactSales' AS varchar(50)) AS table_name, CAST('sum_Quantity' AS varchar(50)) AS metric, CAST(SUM(CAST(Quantity AS bigint)) AS decimal(38,4)) AS metric_value FROM dbo.FactSales
UNION ALL SELECT CAST('FactSales' AS varchar(50)) AS table_name, CAST('distinct_OrderId' AS varchar(50)) AS metric, CAST(COUNT(DISTINCT OrderId) AS decimal(38,4)) AS metric_value FROM dbo.FactSales
UNION ALL SELECT CAST('FactSales' AS varchar(50)) AS table_name, CAST('min_OrderDate' AS varchar(50)) AS metric, CAST(CONVERT(varchar(8), MIN(OrderDate), 112) AS decimal(38,4)) AS metric_value FROM dbo.FactSales
UNION ALL SELECT CAST('FactSales' AS varchar(50)) AS table_name, CAST('max_OrderDate' AS varchar(50)) AS metric, CAST(CONVERT(varchar(8), MAX(OrderDate), 112) AS decimal(38,4)) AS metric_value FROM dbo.FactSales;

-- STEP 2. Compare source and target
SELECT COALESCE(s.table_name, t.table_name) AS table_name, COALESCE(s.metric, t.metric) AS metric,
       s.metric_value AS source_value, t.metric_value AS target_value,
       COALESCE(t.metric_value, 0) - COALESCE(s.metric_value, 0) AS difference,
       CASE WHEN s.metric_value = t.metric_value THEN 'PASS' ELSE 'FAIL' END AS result
FROM dbo.recon_source s
FULL OUTER JOIN dbo.vw_recon_target t ON t.table_name = s.table_name AND t.metric = s.metric
ORDER BY table_name, metric;

-- STEP 3. Demo only: make a mistake on purpose
DELETE FROM dbo.FactSales WHERE OrderId IN (101, 202, 303, 404, 505);

-- STEP 4. Run STEP 2 again. Then find the missing orders
SELECT n.n AS missing_order_id
FROM dbo.Numbers n
LEFT JOIN dbo.FactSales f ON f.OrderId = n.n
WHERE f.OrderId IS NULL
ORDER BY n.n;

-- STEP 5. Find duplicate orders (must return no rows)
SELECT OrderId, COUNT(*) AS copies FROM dbo.FactSales GROUP BY OrderId HAVING COUNT(*) > 1;

-- STEP 6. Totals by store. Run the same query in the source and compare the two results
SELECT s.StoreName, COUNT(*) AS orders, SUM(f.Amount) AS total_amount
FROM dbo.FactSales f JOIN dbo.DimStore s ON s.StoreKey = f.StoreKey
GROUP BY s.StoreName ORDER BY s.StoreName;
