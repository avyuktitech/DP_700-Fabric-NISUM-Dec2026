-- STEP 1. Depot access per user. 'ALL' means every depot.
-- The account that runs dw.usp_load_fleet must have 'ALL', otherwise the load cannot see all rows.
CREATE TABLE sec.user_depot (user_name varchar(200) NOT NULL, depot varchar(50) NOT NULL);
INSERT INTO sec.user_depot VALUES ('user25@shrestanitech.com', 'ALL'), ('user13@shrestanitech.com', 'Mumbai');

-- STEP 2. Row-level security: filter function
CREATE FUNCTION sec.fn_depot_filter (@depot AS varchar(50))
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN SELECT 1 AS allowed
       FROM sec.user_depot u
       WHERE u.user_name = USER_NAME() AND (u.depot = @depot OR u.depot = 'ALL');

-- STEP 3. Row-level security: apply it to trips, drivers and speeding
CREATE SECURITY POLICY sec.depot_policy
ADD FILTER PREDICATE sec.fn_depot_filter(depot) ON dw.fact_trip,
ADD FILTER PREDICATE sec.fn_depot_filter(depot) ON dw.dim_driver,
ADD FILTER PREDICATE sec.fn_depot_filter(depot) ON dw.vehicle_speed
WITH (STATE = ON);

-- STEP 4. Dynamic data masking on the driver phone number
ALTER TABLE dw.dim_driver ALTER COLUMN phone ADD MASKED WITH (FUNCTION = 'partial(0,"XXXXXX",4)');

-- STEP 5. Object and column security: the depot manager gets the trip view without tolls, plus speeding
GRANT SELECT ON dw.v_trips (full_date, month_name, depot, reg_no, vehicle_type, driver_name, phone, trip_id,
    status, planned_minutes, actual_minutes, delay_minutes, is_on_time, distance_km) TO [user13@shrestanitech.com];
GRANT SELECT ON dw.vehicle_speed TO [user13@shrestanitech.com];

-- STEP 6. Test: sign in as user13 and run these one at a time
SELECT depot, COUNT(*) AS trips_seen FROM dw.v_trips GROUP BY depot;      -- only Mumbai
SELECT TOP 5 driver_name, phone FROM dw.v_trips;                           -- phone is masked
SELECT reg_no, depot FROM dw.vehicle_speed;                                -- only Mumbai vehicles
SELECT SUM(toll_amount) FROM dw.v_trips;                                   -- permission error
SELECT COUNT(*) FROM dw.fact_trip;                                         -- permission error
