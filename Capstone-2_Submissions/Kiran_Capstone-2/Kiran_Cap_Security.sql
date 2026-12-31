-- STEP 1. Who can see which depot? 'ALL' means every depot.
-- The account that runs the load MUST have 'ALL'. Otherwise the load cannot see (or replace) all rows.
CREATE TABLE sec.user_depot (user_name varchar(200) NOT NULL, depot varchar(50) NOT NULL);
INSERT INTO sec.user_depot VALUES ('user25@shrestanitech.com', 'ALL'), ('user13@shrestanitech.com', 'Bengaluru');

-- STEP 2. Row-level security: rule function
CREATE FUNCTION sec.fn_depot_filter (@depot AS varchar(50))
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN SELECT 1 AS allowed
       FROM sec.user_depot u
       WHERE u.user_name = USER_NAME() AND (u.depot = @depot OR u.depot = 'ALL');

-- STEP 3. Row-level security: switch it on
CREATE SECURITY POLICY sec.depot_policy
ADD FILTER PREDICATE sec.fn_depot_filter(depot) ON dw.dim_vehicle
WITH (STATE = ON);

-- STEP 4. Dynamic data masking on driver phone
ALTER TABLE dw.dim_driver ALTER COLUMN phone ADD MASKED WITH (FUNCTION = 'partial(0, "XXXXXX", 4)');

-- STEP 5. Object and column security: user13 gets the report view, without the toll_amount column
GRANT SELECT ON dw.v_trips (full_date, depot, reg_no, vehicle_type, driver_name, phone,
    trip_id, status, distance_km, is_on_time, max_speed_kmh, speeding_events) TO [user13@shrestanitech.com];

-- STEP 6. Test: sign in as user13 and run these one at a time
SELECT depot, COUNT(*) AS trips_seen FROM dw.v_trips GROUP BY depot;     -- only Bengaluru
SELECT TOP 5 driver_name, phone FROM dw.v_trips;                        -- phone is masked
SELECT SUM(toll_amount) FROM dw.v_trips;                                -- permission error
SELECT COUNT(*) FROM dw.fact_trips;                                     -- permission error
