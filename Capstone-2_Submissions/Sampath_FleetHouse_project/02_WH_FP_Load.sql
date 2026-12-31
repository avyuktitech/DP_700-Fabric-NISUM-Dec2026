-- FleetPulse warehouse load
-- Run 01_WH_FleetPulse_Setup.sql first.
-- Open this file in the Fabric warehouse: New SQL query.
-- Reads gold tables from lakehouse Sampath_LH_FleetPulse.
-- If your lakehouse name is different, replace Sampath_LH_FleetPulse before you run.

-- STEP 4. One procedure loads everything in one transaction
CREATE OR ALTER PROCEDURE dw.usp_load_trips
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @old_wm datetime2(6), @new_wm datetime2(6), @rows bigint;

    SELECT @old_wm = COALESCE(MAX(watermark), '1900-01-01')
    FROM dw.load_log
    WHERE status = 'Succeeded';

    SELECT @new_wm = COALESCE(MAX(modified_at), @old_wm)
    FROM Sampath_LH_FleetPulse.gold.fact_trip;

    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM dw.depot_ontime;
        INSERT INTO dw.depot_ontime (depot, completed_trips, on_time_trips, on_time_pct, [rank])
        SELECT depot, completed_trips, on_time_trips, on_time_pct, [rank]
        FROM Sampath_LH_FleetPulse.gold.depot_ontime;

        DELETE FROM dw.driver_top3;
        INSERT INTO dw.driver_top3 (depot, driver_id, driver_name, completed_trips, on_time_trips, on_time_pct, [rank])
        SELECT depot, driver_id, driver_name, completed_trips, on_time_trips, on_time_pct, [rank]
        FROM Sampath_LH_FleetPulse.gold.driver_top3;

        DELETE FROM dw.speeding_vehicle;
        INSERT INTO dw.speeding_vehicle (vehicle_id, reg_no, depot, speeding_events, max_speed_kmh, last_event_ts)
        SELECT vehicle_id, reg_no, depot, speeding_events, max_speed_kmh, last_event_ts
        FROM Sampath_LH_FleetPulse.gold.speeding_vehicle;

        MERGE dw.fact_trip AS t
        USING (
            SELECT trip_id, vehicle_id, reg_no, vehicle_type, depot, driver_id, driver_name, driver_depot,
                   start_ts, planned_end_ts, actual_end_ts, distance_km, toll_amount, status,
                   delay_minutes, is_on_time, dq_flag, modified_at
            FROM Sampath_LH_FleetPulse.gold.fact_trip
            WHERE modified_at > @old_wm
        ) AS s
        ON t.trip_id = s.trip_id
        WHEN MATCHED THEN UPDATE SET
            vehicle_id = s.vehicle_id,
            reg_no = s.reg_no,
            vehicle_type = s.vehicle_type,
            depot = s.depot,
            driver_id = s.driver_id,
            driver_name = s.driver_name,
            driver_depot = s.driver_depot,
            start_ts = s.start_ts,
            planned_end_ts = s.planned_end_ts,
            actual_end_ts = s.actual_end_ts,
            distance_km = s.distance_km,
            toll_amount = s.toll_amount,
            status = s.status,
            delay_minutes = s.delay_minutes,
            is_on_time = s.is_on_time,
            dq_flag = s.dq_flag,
            modified_at = s.modified_at
        WHEN NOT MATCHED THEN INSERT (
            trip_id, vehicle_id, reg_no, vehicle_type, depot, driver_id, driver_name, driver_depot,
            start_ts, planned_end_ts, actual_end_ts, distance_km, toll_amount, status,
            delay_minutes, is_on_time, dq_flag, modified_at
        )
        VALUES (
            s.trip_id, s.vehicle_id, s.reg_no, s.vehicle_type, s.depot, s.driver_id, s.driver_name, s.driver_depot,
            s.start_ts, s.planned_end_ts, s.actual_end_ts, s.distance_km, s.toll_amount, s.status,
            s.delay_minutes, s.is_on_time, s.dq_flag, s.modified_at
        );
        SET @rows = @@ROWCOUNT;

        -- Day-2 deletes are already gone from gold.fact_trip. Remove them from the warehouse too.
        DELETE FROM dw.fact_trip
        WHERE trip_id NOT IN (SELECT trip_id FROM LH_FleetPulse_raju.gold.fact_trip);

        INSERT INTO dw.load_log VALUES (SYSUTCDATETIME(), @new_wm, @rows, 'Succeeded');
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;

-- STEP 5. Run it and check
EXEC dw.usp_load_trips;
SELECT * FROM dw.load_log ORDER BY load_time;
SELECT COUNT(*) AS warehouse_trips FROM dw.fact_trip;
SELECT COUNT(*) AS lakehouse_trips FROM Sampath_LH_FleetPulse.gold.fact_trip;
