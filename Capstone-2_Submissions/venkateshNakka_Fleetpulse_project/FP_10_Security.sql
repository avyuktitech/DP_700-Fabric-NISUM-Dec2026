-- User-depot mapping
IF OBJECT_ID('sec.user_depot', 'U') IS NULL
   CREATE TABLE sec.user_depot (
       user_name VARCHAR(256),
       depot VARCHAR(100)
   );
IF NOT EXISTS (
   SELECT 1 FROM sec.user_depot
   WHERE user_name = USER_NAME()
)
   INSERT INTO sec.user_depot
   VALUES (USER_NAME(), 'ALL');
GO
-- Security predicate
CREATE FUNCTION sec.fn_report_depot(@depot VARCHAR(100))
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
SELECT 1 AS allowed
FROM sec.user_depot
WHERE user_name = USER_NAME()
AND (depot = @depot OR depot = 'ALL');
GO
-- Row-level security
CREATE SECURITY POLICY sec.depot_policy
ADD FILTER PREDICATE sec.fn_report_depot(depot)
ON fleet.dim_vehicles
WITH (STATE = ON);
-- Dynamic Data Masking
ALTER TABLE fleet.dim_drivers
ALTER COLUMN phone
ADD MASKED WITH (FUNCTION = 'partial(0,"XXXXXX",4)');
-- Column-level and object-level permissions
CREATE ROLE fleet_depot_reader;
GRANT SELECT ON fleet.v_trips
(trip_id, driver_name, phone, reg_no,
vehicle_type, depot, status, distance_km,
planned_end_ts, actual_end_ts, delay_minutes)
TO fleet_depot_reader;
-- Test Row-Level Security
UPDATE sec.user_depot
SET depot = 'Chennai'
WHERE user_name = USER_NAME();
SELECT depot, COUNT(*) AS trips
FROM fleet.v_trips
GROUP BY depot;
-- Restore your access
UPDATE sec.user_depot
SET depot = 'ALL'
WHERE user_name = USER_NAME();