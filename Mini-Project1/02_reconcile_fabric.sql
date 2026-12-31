-- Run in WH_TrustBank. Run ONE step at a time.
-- STEP 1. The same metrics on the migrated tables
CREATE OR ALTER VIEW bank.vw_recon_target AS
SELECT CAST('branch_row_count' AS varchar(50)) AS metric, CAST(COUNT_BIG(*) AS decimal(38,4)) AS metric_value FROM bank.DimBranch
UNION ALL SELECT CAST('payment_row_count' AS varchar(50)) AS metric, CAST(COUNT_BIG(*) AS decimal(38,4)) AS metric_value FROM bank.FactPayment
UNION ALL SELECT CAST('payment_unique_ids' AS varchar(50)) AS metric, CAST(COUNT(DISTINCT PaymentId) AS decimal(38,4)) AS metric_value FROM bank.FactPayment
UNION ALL SELECT CAST('payment_total_amount' AS varchar(50)) AS metric, CAST(SUM(Amount) AS decimal(38,4)) AS metric_value FROM bank.FactPayment
UNION ALL SELECT CAST('payment_last_date' AS varchar(50)) AS metric, CAST(CONVERT(varchar(8), MAX(PaidOn), 112) AS decimal(38,4)) AS metric_value FROM bank.FactPayment;

-- STEP 2. Compare
SELECT s.metric, s.metric_value AS synapse, t.metric_value AS fabric,
       CASE WHEN s.metric_value = t.metric_value THEN 'PASS' ELSE 'FAIL' END AS result
FROM bank.recon_source s LEFT JOIN bank.vw_recon_target t ON t.metric = s.metric
ORDER BY s.metric;
