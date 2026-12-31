-- Run in Synapse Studio. Connect to: Built-in (serverless). Run ONE step at a time.
-- STEP 1. Database
CREATE DATABASE clinic_sql COLLATE Latin1_General_100_BIN2_UTF8;

-- STEP 2. Select the database clinic_sql in the toolbar, then create the view on the Delta folder
CREATE VIEW dbo.vw_department_visits AS
SELECT department, COUNT(*) AS visits, SUM(fee) AS total_fee
FROM OPENROWSET(BULK 'https://__STORAGE__.dfs.core.windows.net/curated/clinic/visits/', FORMAT = 'DELTA') AS v
WHERE status = 'Completed'
GROUP BY department;

-- STEP 3. Save this result
SELECT * FROM dbo.vw_department_visits ORDER BY department;
