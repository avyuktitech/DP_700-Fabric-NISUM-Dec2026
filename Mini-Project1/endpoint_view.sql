-- Run in the SQL analytics endpoint of LH_CarePlus. Run ONE step at a time.
-- STEP 1. The same view. OPENROWSET is replaced by the lakehouse table
CREATE VIEW dbo.vw_department_visits AS
SELECT department, COUNT(*) AS visits, SUM(fee) AS total_fee
FROM dbo.visits
WHERE status = 'Completed'
GROUP BY department;

-- STEP 2. Compare with the saved Synapse result
SELECT * FROM dbo.vw_department_visits ORDER BY department;
