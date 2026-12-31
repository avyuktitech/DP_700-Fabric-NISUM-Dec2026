-- Run in dwday12 BEFORE you extract the DACPAC. This table moves to Fabric with the others.
CREATE TABLE bank.recon_source WITH (DISTRIBUTION = ROUND_ROBIN, HEAP) AS
SELECT CAST('branch_row_count' AS varchar(50)) AS metric, CAST(COUNT_BIG(*) AS decimal(38,4)) AS metric_value FROM bank.DimBranch
UNION ALL SELECT CAST('payment_row_count' AS varchar(50)) AS metric, CAST(COUNT_BIG(*) AS decimal(38,4)) AS metric_value FROM bank.FactPayment
UNION ALL SELECT CAST('payment_unique_ids' AS varchar(50)) AS metric, CAST(COUNT(DISTINCT PaymentId) AS decimal(38,4)) AS metric_value FROM bank.FactPayment
UNION ALL SELECT CAST('payment_total_amount' AS varchar(50)) AS metric, CAST(SUM(Amount) AS decimal(38,4)) AS metric_value FROM bank.FactPayment
UNION ALL SELECT CAST('payment_last_date' AS varchar(50)) AS metric, CAST(CONVERT(varchar(8), MAX(PaidOn), 112) AS decimal(38,4)) AS metric_value FROM bank.FactPayment;

SELECT * FROM bank.recon_source ORDER BY metric;
