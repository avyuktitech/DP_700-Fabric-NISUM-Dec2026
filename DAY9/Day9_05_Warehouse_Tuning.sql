-- Run ONE step at a time in the DW_Sales SQL editor: select the step, then click Run.

-- STEP 1. Create a schema (run alone)
CREATE SCHEMA day9;

-- STEP 2. Badly designed table: every column is wide text
CREATE TABLE day9.claims_bad AS
SELECT CAST(claim_id     AS varchar(8000)) AS claim_id,
       CAST(policy_id    AS varchar(8000)) AS policy_id,
       CONVERT(varchar(8000), claim_date, 23) AS claim_date,
       CAST(claim_amount AS varchar(8000)) AS claim_amount,
       CAST(claim_status AS varchar(8000)) AS claim_status,
       CAST(remarks      AS varchar(8000)) AS remarks
FROM LH_Insurance.dbo.day9_claims;

-- STEP 3. Slow query: functions on the filter column
SELECT claim_status, COUNT(*) AS claims,
       SUM(CAST(claim_amount AS decimal(12,2))) AS total_amount
FROM day9.claims_bad
WHERE YEAR(CAST(claim_date AS date)) = 2026
  AND MONTH(CAST(claim_date AS date)) = 3
GROUP BY claim_status
ORDER BY claim_status
OPTION (LABEL = 'DAY9_BAD', USE HINT ('DISABLE_RESULT_SET_CACHE'));

-- STEP 4. Well designed table: correct types, clustered by the filter column
CREATE TABLE day9.claims_good
WITH (CLUSTER BY (claim_date)) AS
SELECT CAST(claim_id     AS varchar(10))   AS claim_id,
       CAST(policy_id    AS varchar(8))    AS policy_id,
       CAST(claim_date   AS date)          AS claim_date,
       CAST(claim_amount AS decimal(12,2)) AS claim_amount,
       CAST(claim_status AS varchar(10))   AS claim_status,
       CAST(remarks      AS varchar(64))   AS remarks
FROM LH_Insurance.dbo.day9_claims;

-- STEP 5. Create statistics on the filter column
CREATE STATISTICS st_claims_good_date
ON day9.claims_good (claim_date) WITH FULLSCAN;

-- STEP 6. Tuned query: plain date range
SELECT claim_status, COUNT(*) AS claims, SUM(claim_amount) AS total_amount
FROM day9.claims_good
WHERE claim_date >= '2026-03-01' AND claim_date < '2026-04-01'
GROUP BY claim_status
ORDER BY claim_status
OPTION (LABEL = 'DAY9_GOOD', USE HINT ('DISABLE_RESULT_SET_CACHE'));

-- STEP 7. Compare in Query Insights (can take up to 15 minutes to appear)
SELECT label, start_time, total_elapsed_time_ms, allocated_cpu_time_ms,
       data_scanned_remote_storage_mb, data_scanned_memory_mb,
       data_scanned_disk_mb, result_cache_hit
FROM queryinsights.exec_requests_history
WHERE label IN ('DAY9_BAD', 'DAY9_GOOD')
ORDER BY start_time;

-- STEP 8. Find other slow queries
SELECT TOP 10 last_run_command, median_total_elapsed_time_ms
FROM queryinsights.long_running_queries
ORDER BY median_total_elapsed_time_ms DESC;

-- STEP 9. See what is running right now
SELECT session_id, status, start_time, total_elapsed_time, command
FROM sys.dm_exec_requests
WHERE status = 'running'
ORDER BY total_elapsed_time DESC;

-- CLEANUP. Run only after the class. This deletes the two demo tables.
DROP TABLE IF EXISTS day9.claims_bad;
DROP TABLE IF EXISTS day9.claims_good;
DROP SCHEMA day9;
