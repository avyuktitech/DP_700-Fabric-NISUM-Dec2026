-- Missing dimensions

IF OBJECT_ID('fleet.dim_depot', 'U') IS NULL

    CREATE TABLE fleet.dim_depot AS

    SELECT * FROM LH_fleet.dbo.gold_dim_depot;

IF OBJECT_ID('fleet.dim_date', 'U') IS NULL

    CREATE TABLE fleet.dim_date AS

    SELECT * FROM LH_fleet.dbo.gold_dim_date;

-- Audit log

IF OBJECT_ID('fleet.load_log', 'U') IS NULL

    CREATE TABLE fleet.load_log (

        load_time DATETIME2(6),

        watermark DATETIME2(6),

        trip_count BIGINT,

        status VARCHAR(20)

    );

GO

-- Incremental load procedure

CREATE OR ALTER PROCEDURE fleet.usp_load_fleet

AS

BEGIN

    DECLARE @wm DATETIME2(6);

    SELECT @wm = MAX(watermark)

    FROM fleet.load_log

    WHERE status = 'SUCCESS';

    IF NOT EXISTS (

        SELECT 1 FROM LH_fleet.dbo.silver_trips_clean

    )

        THROW 50001, 'Source is empty', 1;

    MERGE fleet.fact_trips AS T

    USING LH_fleet.dbo.silver_trips_clean AS S

    ON T.trip_id = S.trip_id

    WHEN MATCHED AND

        (@wm IS NULL OR S.modified_at > @wm)

    THEN UPDATE SET

        T.actual_end_ts = S.actual_end_ts,

        T.status = S.status,

        T.distance_km = S.distance_km,

        T.modified_at = S.modified_at,

        T.driver_id = S.driver_id,

        T.vehicle_id = S.vehicle_id,

        T.start_ts = S.start_ts,

        T.planned_end_ts = S.planned_end_ts,

        T.toll_amount = S.toll_amount,

        T.op = S.op

    WHEN NOT MATCHED BY TARGET THEN

        INSERT (trip_id, vehicle_id, driver_id,

                start_ts, planned_end_ts, actual_end_ts,

                distance_km, status, modified_at, op, toll_amount)

        VALUES (S.trip_id, S.vehicle_id, S.driver_id,

                S.start_ts, S.planned_end_ts, S.actual_end_ts,

                S.distance_km, S.status, S.modified_at, S.op, S.toll_amount)

    WHEN NOT MATCHED BY SOURCE THEN DELETE;

    INSERT INTO fleet.load_log

    SELECT SYSUTCDATETIME(), MAX(modified_at),

           COUNT_BIG(*), 'SUCCESS'

    FROM LH_fleet.dbo.silver_trips_clean;

END;

GO

EXEC fleet.usp_load_fleet;

SELECT * FROM fleet.load_log;