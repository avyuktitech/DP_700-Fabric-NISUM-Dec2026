SELECT 'Lakehouse Trips' AS check_name,
      COUNT(*) AS total
FROM LH_fleet.dbo.silver_trips_clean
UNION ALL
SELECT 'Warehouse Trips', COUNT(*)
FROM fleet.fact_trips
UNION ALL
SELECT 'Reporting View', COUNT(*)
FROM fleet.v_trips;
SELECT name, is_enabled
FROM sys.security_policies;
SELECT name, masking_function
FROM sys.masked_columns
WHERE object_id = OBJECT_ID('fleet.dim_drivers');
SELECT * FROM fleet.load_log;