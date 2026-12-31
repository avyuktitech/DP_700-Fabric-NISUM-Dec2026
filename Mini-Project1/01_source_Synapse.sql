-- Run in Synapse Studio, connected to the dedicated SQL pool dwday12. Run ONE step at a time.
-- STEP 1. Schema
CREATE SCHEMA bank;

-- STEP 2. Helper table with the numbers 1 to 10000
CREATE TABLE bank.Numbers WITH (DISTRIBUTION = ROUND_ROBIN, HEAP) AS
SELECT CAST(a.d + 10 * b.d + 100 * c.d + 1000 * e.d + 1 AS int) AS n
FROM (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) a
CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b
CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) c
CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) e;

-- STEP 3. Tables
CREATE TABLE bank.DimBranch (BranchId int NOT NULL, BranchName nvarchar(50) NOT NULL, IsUrban tinyint NOT NULL)
WITH (DISTRIBUTION = REPLICATE, CLUSTERED COLUMNSTORE INDEX);
CREATE TABLE bank.FactPayment (PaymentId int NOT NULL, LoanId int NOT NULL, BranchId int NOT NULL,
    PaidOn datetime NOT NULL, Amount money NOT NULL, PayMode nvarchar(20) NOT NULL)
WITH (DISTRIBUTION = HASH(LoanId), CLUSTERED COLUMNSTORE INDEX);
CREATE TABLE bank.StgPayment (PaymentId int NOT NULL, LoanId int NOT NULL, BranchId int NOT NULL,
    PaidOn datetime NOT NULL, Amount money NOT NULL, PayMode nvarchar(20) NOT NULL)
WITH (DISTRIBUTION = ROUND_ROBIN, HEAP);

-- STEP 4. Data: 4 branches and 10,000 payments
INSERT INTO bank.DimBranch
SELECT n, CASE n WHEN 1 THEN 'Bengaluru' WHEN 2 THEN 'Mumbai' WHEN 3 THEN 'Mysuru' ELSE 'Nashik' END, CASE WHEN n <= 2 THEN 1 ELSE 0 END
FROM bank.Numbers WHERE n <= 4;
INSERT INTO bank.FactPayment
SELECT n, n % 1000 + 1, n % 4 + 1, DATEADD(DAY, n % 180, CAST('2026-01-01' AS datetime)),
       CAST(1000 + n % 500 + 0.75 AS money), CASE n % 3 WHEN 0 THEN 'UPI' WHEN 1 THEN 'Card' ELSE 'Cash' END
FROM bank.Numbers;

-- STEP 5. A view
CREATE VIEW bank.vw_BranchCollection AS
SELECT b.BranchName, COUNT(*) AS Payments, SUM(p.Amount) AS TotalAmount
FROM bank.FactPayment p JOIN bank.DimBranch b ON b.BranchId = p.BranchId
GROUP BY b.BranchName;

-- STEP 6. The daily load. SET TRANSACTION ISOLATION LEVEL is not supported in Fabric
CREATE PROCEDURE bank.usp_LoadPayment AS
BEGIN
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DELETE FROM bank.FactPayment WHERE PaymentId IN (SELECT PaymentId FROM bank.StgPayment);
    INSERT INTO bank.FactPayment (PaymentId, LoanId, BranchId, PaidOn, Amount, PayMode)
    SELECT PaymentId, LoanId, BranchId, PaidOn, Amount, PayMode FROM bank.StgPayment;
    TRUNCATE TABLE bank.StgPayment;
END;

-- STEP 7. A materialized view. Not supported in Fabric
CREATE MATERIALIZED VIEW bank.mv_LoanTotal WITH (DISTRIBUTION = HASH(LoanId)) AS
SELECT LoanId, COUNT_BIG(*) AS Payments, SUM(Amount) AS TotalAmount
FROM bank.FactPayment GROUP BY LoanId;
