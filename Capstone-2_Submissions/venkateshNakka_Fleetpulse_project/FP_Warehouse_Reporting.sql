CREATE OR ALTER VIEW fleet.v_trips AS
SELECT
   T.trip_id,
   D.driver_name,
   D.phone,
   V.reg_no,
   V.vehicle_type,
   V.depot,
   T.status,
   T.distance_km,
   T.toll_amount,
   T.planned_end_ts,
   T.actual_end_ts,
   DATEDIFF(MINUTE, T.planned_end_ts,
          T.actual_end_ts) AS delay_minutes
FROM fleet.fact_trips T
JOIN fleet.dim_drivers D
   ON T.driver_id = D.driver_id
JOIN fleet.dim_vehicles V
   ON T.vehicle_id = V.vehicle_id;
GO
SELECT TOP 10 * FROM fleet.v_trips;
SELECT depot,
   COUNT(*) AS completed_trips,
   ROUND(100.0 * SUM(
       CASE WHEN actual_end_ts <= planned_end_ts
       THEN 1 ELSE 0 END) / COUNT(*), 2) AS on_time_pct
FROM fleet.v_trips
WHERE status = 'Completed'
AND actual_end_ts IS NOT NULL
AND planned_end_ts IS NOT NULL
GROUP BY depot
ORDER BY on_time_pct;