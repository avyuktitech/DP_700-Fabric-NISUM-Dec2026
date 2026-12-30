-- FleetPulse Power BI source views and check queries
-- Run 01, 02, and 03 warehouse SQL files first.
-- Open this file in the Fabric warehouse: New SQL query.
-- Then create the Power BI semantic model from these dw objects.

-- STEP 8. Views that Power BI can use as report tables
CREATE OR ALTER VIEW dw.v_depot_ontime AS
SELECT depot, completed_trips, on_time_trips, on_time_pct, [rank],
       CASE WHEN [rank] = 1 THEN 'Lowest on-time depot' ELSE 'Other depot' END AS on_time_flag
FROM dw.depot_ontime;

CREATE OR ALTER VIEW dw.v_driver_top3 AS
SELECT depot, driver_id, driver_name, completed_trips, on_time_trips, on_time_pct, [rank]
FROM dw.driver_top3;

CREATE OR ALTER VIEW dw.v_speeding_vehicle AS
SELECT vehicle_id, reg_no, depot, speeding_events, max_speed_kmh, last_event_ts
FROM dw.speeding_vehicle;

CREATE OR ALTER VIEW dw.v_trip_status AS
SELECT depot, status,
       COUNT(*) AS trip_count,
       SUM(CASE WHEN is_on_time = 1 THEN 1 ELSE 0 END) AS on_time_trips,
       SUM(CASE WHEN actual_end_ts IS NOT NULL THEN 1 ELSE 0 END) AS completed_trips,
       SUM(distance_km) AS total_distance_km,
       SUM(toll_amount) AS total_toll_amount
FROM dw.fact_trip
GROUP BY depot, status;

-- STEP 9. Check queries. Compare these numbers with the Power BI cards and tables.

-- 9a. Lowest on-time depot
SELECT depot, completed_trips, on_time_trips, on_time_pct, [rank]
FROM dw.v_depot_ontime
ORDER BY [rank], depot;

-- 9b. Top 3 drivers in each depot
SELECT depot, [rank], driver_id, driver_name, completed_trips, on_time_trips, on_time_pct
FROM dw.v_driver_top3
ORDER BY depot, [rank];

-- 9c. Speeding vehicles and home depot
SELECT depot, COUNT(*) AS speeding_vehicles, SUM(speeding_events) AS speeding_events
FROM dw.v_speeding_vehicle
GROUP BY depot
ORDER BY speeding_events DESC;

SELECT vehicle_id, reg_no, depot, speeding_events, max_speed_kmh, last_event_ts
FROM dw.v_speeding_vehicle
ORDER BY speeding_events DESC, vehicle_id;

-- 9d. Depot trip counts. A depot manager report must match one of these counts.
SELECT depot, COUNT(*) AS trips
FROM dw.v_trips
GROUP BY depot
ORDER BY depot;

-- 9e. Load status
SELECT TOP 5 load_time, watermark, rows_changed, status
FROM dw.load_log
ORDER BY load_time DESC;
