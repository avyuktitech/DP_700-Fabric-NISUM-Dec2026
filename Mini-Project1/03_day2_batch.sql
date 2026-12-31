-- Run in BOTH systems: dwday12 and WH_TrustBank. Run ONE step at a time.
-- STEP 1. New batch: 100 corrected payments (9901 to 10000) and 400 new payments (10001 to 10400)
TRUNCATE TABLE bank.StgPayment;
INSERT INTO bank.StgPayment (PaymentId, LoanId, BranchId, PaidOn, Amount, PayMode)
SELECT n + 9900, n % 1000 + 1, n % 4 + 1, CAST('2026-07-01' AS datetime2(0)),
       CAST(2000 + n % 50 + 0.50 AS decimal(19,4)), 'UPI'
FROM bank.Numbers WHERE n <= 500;

-- STEP 2. Run the daily load
EXEC bank.usp_LoadPayment;

-- STEP 3. Compare the two results
SELECT COUNT_BIG(*) AS row_count, COUNT(DISTINCT PaymentId) AS unique_payments, SUM(Amount) AS total_amount
FROM bank.FactPayment;
SELECT * FROM bank.vw_BranchCollection ORDER BY BranchName;
