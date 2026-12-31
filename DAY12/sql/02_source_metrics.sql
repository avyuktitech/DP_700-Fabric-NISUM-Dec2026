-- Run in the SOURCE (dedicated SQL pool dwday12), after loading and BEFORE you extract the DACPAC.
-- The table recon_source moves to Fabric together with the other tables.
CREATE TABLE dbo.recon_source WITH (DISTRIBUTION = ROUND_ROBIN, HEAP) AS
SELECT CAST('DimStore' AS varchar(50)) AS table_name, CAST('row_count' AS varchar(50)) AS metric, CAST(COUNT_BIG(*) AS decimal(38,4)) AS metric_value FROM dbo.DimStore
UNION ALL SELECT CAST('DimProduct' AS varchar(50)) AS table_name, CAST('row_count' AS varchar(50)) AS metric, CAST(COUNT_BIG(*) AS decimal(38,4)) AS metric_value FROM dbo.DimProduct
UNION ALL SELECT CAST('DimProduct' AS varchar(50)) AS table_name, CAST('sum_ListPrice' AS varchar(50)) AS metric, CAST(SUM(ListPrice) AS decimal(38,4)) AS metric_value FROM dbo.DimProduct
UNION ALL SELECT CAST('FactSales' AS varchar(50)) AS table_name, CAST('row_count' AS varchar(50)) AS metric, CAST(COUNT_BIG(*) AS decimal(38,4)) AS metric_value FROM dbo.FactSales
UNION ALL SELECT CAST('FactSales' AS varchar(50)) AS table_name, CAST('sum_Amount' AS varchar(50)) AS metric, CAST(SUM(Amount) AS decimal(38,4)) AS metric_value FROM dbo.FactSales
UNION ALL SELECT CAST('FactSales' AS varchar(50)) AS table_name, CAST('sum_Quantity' AS varchar(50)) AS metric, CAST(SUM(CAST(Quantity AS bigint)) AS decimal(38,4)) AS metric_value FROM dbo.FactSales
UNION ALL SELECT CAST('FactSales' AS varchar(50)) AS table_name, CAST('distinct_OrderId' AS varchar(50)) AS metric, CAST(COUNT(DISTINCT OrderId) AS decimal(38,4)) AS metric_value FROM dbo.FactSales
UNION ALL SELECT CAST('FactSales' AS varchar(50)) AS table_name, CAST('min_OrderDate' AS varchar(50)) AS metric, CAST(CONVERT(varchar(8), MIN(OrderDate), 112) AS decimal(38,4)) AS metric_value FROM dbo.FactSales
UNION ALL SELECT CAST('FactSales' AS varchar(50)) AS table_name, CAST('max_OrderDate' AS varchar(50)) AS metric, CAST(CONVERT(varchar(8), MAX(OrderDate), 112) AS decimal(38,4)) AS metric_value FROM dbo.FactSales;

SELECT * FROM dbo.recon_source ORDER BY table_name, metric;
