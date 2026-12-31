-- Run in WH_TrustBank, or in the "Fix problems" step of the assistant. Run ONE step at a time.
-- STEP 1. The procedure without the isolation level line
CREATE OR ALTER PROCEDURE bank.usp_LoadPayment AS
BEGIN
    DELETE FROM bank.FactPayment WHERE PaymentId IN (SELECT PaymentId FROM bank.StgPayment);
    INSERT INTO bank.FactPayment (PaymentId, LoanId, BranchId, PaidOn, Amount, PayMode)
    SELECT PaymentId, LoanId, BranchId, PaidOn, Amount, PayMode FROM bank.StgPayment;
    TRUNCATE TABLE bank.StgPayment;
END;

-- STEP 2. A normal view in place of the materialized view
CREATE OR ALTER VIEW bank.mv_LoanTotal AS
SELECT LoanId, COUNT_BIG(*) AS Payments, SUM(Amount) AS TotalAmount
FROM bank.FactPayment GROUP BY LoanId;
