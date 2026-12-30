-- FleetPulse warehouse reports
-- Run 01_WH_FleetPulse_Setup.sql and 02_WH_FleetPulse_Load.sql first.
-- Open this file in the Fabric warehouse: New SQL query.

-- STEP 6. View for reports
CREATE OR ALTER VIEW dw.v_trips AS
SELECT trip_id, vehicle_id, reg_no, vehicle_type, depot, driver_id, driver_name, driver_depot,
       start_ts, planned_end_ts, actual_end_ts, distance_km, toll_amount, status,
       delay_minutes, is_on_time, dq_flag, modified_at
FROM dw.fact_trip;

-- STEP 7. Business questions

-- 7a. Which depot has the lowest on-time percentage? Rank 1 is the lowest.
SELECT depot, completed_trips, on_time_trips, on_time_pct, [rank]
FROM dw.depot_ontime
ORDER BY [rank], depot;

-- 7b. Which drivers are the top 3 in each depot?
SELECT depot, [rank], driver_id, driver_name, completed_trips, on_time_trips, on_time_pct
FROM dw.driver_top3
ORDER BY depot, [rank];

-- 7c. Which vehicles are speeding, and where are they based?
SELECT vehicle_id, reg_no, depot, speeding_events, max_speed_kmh, last_event_ts
FROM dw.speeding_vehicle
ORDER BY speeding_events DESC, vehicle_id;

-- 7d. Can a depot manager see only the trips of that depot?
-- Change the depot name to Mumbai, Delhi, Bengaluru, or Chennai.
SELECT trip_id, vehicle_id, reg_no, driver_name, start_ts, status, delay_minutes, is_on_time
FROM dw.v_trips
WHERE depot = 'Mumbai'
ORDER BY trip_id;
