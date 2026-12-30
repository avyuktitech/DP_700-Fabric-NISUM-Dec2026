-- 02 | Run this entire batch in FleetPulse_WH after notebooks 01 through 05.
-- Full refresh. Do not use with manually maintained destination data.
-- Change LH_Transport and source schema as needed. For live GPS replace
-- fp_g_gps_demo with fp_g_gps_live throughout this and the validation script.
-- Run after the Lakehouse SQL endpoint has synced. Avoid concurrent refreshes.
BEGIN TRY
    BEGIN TRANSACTION;
    IF NOT EXISTS (SELECT 1 FROM [LH_Transport].[dbo].[fp_s_depots]) THROW 51000, 'Empty fp_s_depots. Refresh cancelled.', 1;
    IF NOT EXISTS (SELECT 1 FROM [LH_Transport].[dbo].[fp_g_trips]) THROW 51000, 'Empty fp_g_trips. Refresh cancelled.', 1;
    IF NOT EXISTS (SELECT 1 FROM [LH_Transport].[dbo].[fp_s_access]) THROW 51000, 'Empty fp_s_access. Refresh cancelled.', 1;

    DELETE FROM dbo.UserAccess;
    DELETE FROM dbo.AggDriverPerformance;
    DELETE FROM dbo.AggDepotPerformance;
    DELETE FROM dbo.FactGPS;
    DELETE FROM dbo.FactTrips;
    DELETE FROM dbo.DimDate;
    DELETE FROM dbo.DimVehicle;
    DELETE FROM dbo.DimDriver;
    DELETE FROM dbo.DimDepot;

    INSERT INTO dbo.DimDepot ([depot_id], [city])
    SELECT [depot_id], [city]
    FROM [LH_Transport].[dbo].[fp_s_depots];

    INSERT INTO dbo.DimDriver ([driver_id], [driver_name], [depot_id])
    SELECT [driver_id], [driver_name], [depot_id]
    FROM [LH_Transport].[dbo].[fp_s_drivers];

    INSERT INTO dbo.DimVehicle ([vehicle_id], [depot_id])
    SELECT [vehicle_id], [depot_id]
    FROM [LH_Transport].[dbo].[fp_s_vehicles];

    INSERT INTO dbo.FactTrips ([trip_id], [vehicle_id], [driver_id], [depot_id], [scheduled_date_key], [scheduled_ts], [actual_ts], [status], [on_time], [delay_minutes])
    SELECT [trip_id], [vehicle_id], [driver_id], [depot_id], CONVERT(int, CONVERT(char(8), [scheduled_ts], 112)), [scheduled_ts], [actual_ts], [status], [on_time], [delay_minutes]
    FROM [LH_Transport].[dbo].[fp_g_trips];

    INSERT INTO dbo.FactGPS ([event_id], [vehicle_id], [depot_id], [event_date_key], [event_ts], [speed_kmh], [is_speeding])
    SELECT [event_id], [vehicle_id], [depot_id], CONVERT(int, CONVERT(char(8), [event_ts], 112)), [event_ts], [speed_kmh], [is_speeding]
    FROM [LH_Transport].[dbo].[fp_g_gps_demo];

    INSERT INTO dbo.AggDepotPerformance ([depot_id], [city], [completed], [on_time_count], [on_time_pct], [avg_delay_minutes])
    SELECT [depot_id], [city], [completed], [on_time_count], [on_time_pct], [avg_delay_minutes]
    FROM [LH_Transport].[dbo].[fp_g_depots];

    INSERT INTO dbo.AggDriverPerformance ([depot_id], [driver_id], [driver_name], [completed], [on_time_pct], [driver_rank])
    SELECT [depot_id], [driver_id], [driver_name], [completed], [on_time_pct], [driver_rank]
    FROM [LH_Transport].[dbo].[fp_g_drivers];

    INSERT INTO dbo.UserAccess ([email], [depot_id])
    SELECT [email], [depot_id]
    FROM [LH_Transport].[dbo].[fp_s_access];

    -- Build a continuous calendar covering complete years of both facts.
    DECLARE @first date, @last date;
    SELECT @first = DATEFROMPARTS(YEAR(MIN(dt)),1,1),
           @last = DATEFROMPARTS(YEAR(MAX(dt)),12,31)
    FROM (
        SELECT scheduled_ts AS dt FROM dbo.FactTrips
        UNION ALL SELECT actual_ts FROM dbo.FactTrips
        UNION ALL SELECT event_ts FROM dbo.FactGPS
    ) dates;
    IF DATEDIFF(day,@first,@last) >= 100000
        THROW 51001, 'Date range exceeds calendar capacity. Check timestamps.', 1;

    ;WITH digits AS (
        SELECT 0 AS n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
        UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6
        UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9
    ), numbers AS (
        SELECT a.n+10*b.n+100*c.n+1000*d.n+10000*e.n AS n
        FROM digits a CROSS JOIN digits b CROSS JOIN digits c
        CROSS JOIN digits d CROSS JOIN digits e
    ), dates AS (
        SELECT DATEADD(day,n,@first) AS dt FROM numbers
        WHERE n <= DATEDIFF(day,@first,@last)
    )
    INSERT INTO dbo.DimDate (date_key,calendar_date,calendar_year,calendar_quarter,month_number,day_of_month)
    SELECT CONVERT(int,CONVERT(char(8),dt,112)),dt,YEAR(dt),DATEPART(quarter,dt),MONTH(dt),DAY(dt)
    FROM dates;

    IF EXISTS (SELECT trip_id FROM dbo.FactTrips GROUP BY trip_id HAVING COUNT_BIG(*) > 1)
        THROW 51002, 'Duplicate trip IDs. Refresh cancelled.', 1;
    IF EXISTS (SELECT 1 FROM dbo.UserAccess a LEFT JOIN dbo.DimDepot d ON d.depot_id=a.depot_id WHERE d.depot_id IS NULL)
        THROW 51003, 'Unknown depot in UserAccess.', 1;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
