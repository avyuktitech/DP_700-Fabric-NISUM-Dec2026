-- 03 | Source and destination counts should match after a stable refresh.
SELECT 'DimDepot' AS table_name, (SELECT COUNT_BIG(*) FROM [LH_Transport].[dbo].[fp_s_depots]) AS source_rows, COUNT_BIG(*) AS warehouse_rows FROM dbo.DimDepot
UNION ALL
SELECT 'DimDriver' AS table_name, (SELECT COUNT_BIG(*) FROM [LH_Transport].[dbo].[fp_s_drivers]) AS source_rows, COUNT_BIG(*) AS warehouse_rows FROM dbo.DimDriver
UNION ALL
SELECT 'DimVehicle' AS table_name, (SELECT COUNT_BIG(*) FROM [LH_Transport].[dbo].[fp_s_vehicles]) AS source_rows, COUNT_BIG(*) AS warehouse_rows FROM dbo.DimVehicle
UNION ALL
SELECT 'FactTrips' AS table_name, (SELECT COUNT_BIG(*) FROM [LH_Transport].[dbo].[fp_g_trips]) AS source_rows, COUNT_BIG(*) AS warehouse_rows FROM dbo.FactTrips
UNION ALL
SELECT 'FactGPS' AS table_name, (SELECT COUNT_BIG(*) FROM [LH_Transport].[dbo].[fp_g_gps_demo]) AS source_rows, COUNT_BIG(*) AS warehouse_rows FROM dbo.FactGPS
UNION ALL
SELECT 'AggDepotPerformance' AS table_name, (SELECT COUNT_BIG(*) FROM [LH_Transport].[dbo].[fp_g_depots]) AS source_rows, COUNT_BIG(*) AS warehouse_rows FROM dbo.AggDepotPerformance
UNION ALL
SELECT 'AggDriverPerformance' AS table_name, (SELECT COUNT_BIG(*) FROM [LH_Transport].[dbo].[fp_g_drivers]) AS source_rows, COUNT_BIG(*) AS warehouse_rows FROM dbo.AggDriverPerformance
UNION ALL
SELECT 'UserAccess' AS table_name, (SELECT COUNT_BIG(*) FROM [LH_Transport].[dbo].[fp_s_access]) AS source_rows, COUNT_BIG(*) AS warehouse_rows FROM dbo.UserAccess;

-- Initial demo: 365 days in 2026, 400 trips, 500 GPS readings.
SELECT MIN(calendar_date) AS first_day, MAX(calendar_date) AS last_day,
       COUNT_BIG(*) AS days_loaded FROM dbo.DimDate;

-- Expect zero missing relationships. Investigate unassigned GPS events.
SELECT COUNT_BIG(*) AS unmatched_trips FROM dbo.FactTrips t
LEFT JOIN dbo.DimVehicle v ON v.vehicle_id=t.vehicle_id
LEFT JOIN dbo.DimDriver r ON r.driver_id=t.driver_id
LEFT JOIN dbo.DimDepot d ON d.depot_id=t.depot_id
LEFT JOIN dbo.DimDate c ON c.date_key=t.scheduled_date_key
WHERE v.vehicle_id IS NULL OR r.driver_id IS NULL OR d.depot_id IS NULL OR c.date_key IS NULL;

SELECT COUNT_BIG(*) AS unmatched_gps FROM dbo.FactGPS g
LEFT JOIN dbo.DimVehicle v ON v.vehicle_id=g.vehicle_id
LEFT JOIN dbo.DimDepot d ON d.depot_id=g.depot_id
LEFT JOIN dbo.DimDate c ON c.date_key=g.event_date_key
WHERE v.vehicle_id IS NULL OR d.depot_id IS NULL OR c.date_key IS NULL;

-- Initial demo: Delhi is lowest at 55 percent.
SELECT city,completed,on_time_pct FROM dbo.AggDepotPerformance
WHERE completed>0 ORDER BY on_time_pct,city;

SELECT d.city,a.driver_rank,a.driver_name,a.completed,a.on_time_pct
FROM dbo.AggDriverPerformance a JOIN dbo.DimDepot d ON d.depot_id=a.depot_id
WHERE a.driver_rank<=3 ORDER BY d.city,a.driver_rank;

SELECT g.vehicle_id,d.city AS home_depot,COUNT_BIG(*) AS speeding_events,MAX(g.speed_kmh) AS peak_kmh
FROM dbo.FactGPS g LEFT JOIN dbo.DimDepot d ON d.depot_id=g.depot_id
WHERE g.is_speeding=1 GROUP BY g.vehicle_id,d.city ORDER BY peak_kmh DESC;
