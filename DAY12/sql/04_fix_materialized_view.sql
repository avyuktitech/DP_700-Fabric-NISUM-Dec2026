-- Fabric has no materialized views. Use a normal view with the same columns.
CREATE VIEW dbo.mv_SalesByProduct AS
SELECT ProductKey, COUNT_BIG(*) AS Orders, SUM(Amount) AS TotalAmount
FROM dbo.FactSales GROUP BY ProductKey;
