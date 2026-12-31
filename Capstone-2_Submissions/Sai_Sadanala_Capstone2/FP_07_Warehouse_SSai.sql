-- STEP 1. Schemas (run each line alone)
CREATE SCHEMA dw;
CREATE SCHEMA sec;

-- STEP 2. Tables of the star schema and the load log
CREATE TABLE dw.dim_vehicle (vehicle_key bigint NOT NULL, vehicle_id bigint NOT NULL, reg_no varchar(20),
    vehicle_type varchar(20), depot varchar(50));
CREATE TABLE dw.dim_driver (driver_key bigint NOT NULL, driver_id bigint NOT NULL, driver_name varchar(100),
    phone varchar(20), depot varchar(50));
CREATE TABLE dw.dim_date (date_key int NOT NULL, full_date date, year int, month int, month_name varchar(12));
CREATE TABLE dw.fact_trips (trip_id bigint NOT NULL, date_key int, vehicle_key bigint, driver_key bigint, status varchar(20),
    planned_minutes int, actual_minutes int, delay_minutes int, is_late int, distance_km decimal(10,2),
    toll_amount decimal(10,2), speeding_events int, max_speed_kmh float, is_deleted bit, modified_at datetime2(6));
CREATE TABLE dw.load_log (load_time datetime2(6), watermark datetime2(6), rows_changed bigint, status varchar(20));

-- STEP 3. Keys help the optimiser and Power BI. Fabric does not enforce them.
ALTER TABLE dw.dim_vehicle ADD CONSTRAINT pk_vehicle PRIMARY KEY NONCLUSTERED (vehicle_key) NOT ENFORCED;
ALTER TABLE dw.dim_driver  ADD CONSTRAINT pk_driver  PRIMARY KEY NONCLUSTERED (driver_key) NOT ENFORCED;
ALTER TABLE dw.dim_date    ADD CONSTRAINT pk_date    PRIMARY KEY NONCLUSTERED (date_key) NOT ENFORCED;

-- STEP 4. One procedure loads everything in one transaction
CREATE OR ALTER PROCEDURE dw.usp_load_trips
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @old_wm datetime2(6), @new_wm datetime2(6), @rows bigint;
    SELECT @old_wm = COALESCE(MAX(watermark), '1900-01-01') FROM dw.load_log WHERE status = 'Succeeded';
    SELECT @new_wm = COALESCE(MAX(modified_at), @old_wm) FROM LH_Fleet.gold.fact_trips;

    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM dw.dim_vehicle;
        INSERT INTO dw.dim_vehicle
        SELECT vehicle_key, vehicle_id, reg_no, vehicle_type, depot FROM LH_Fleet.gold.dim_vehicle;

        DELETE FROM dw.dim_driver;
        INSERT INTO dw.dim_driver
        SELECT driver_key, driver_id, driver_name, phone, depot FROM LH_Fleet.gold.dim_driver;

        DELETE FROM dw.dim_date;
        INSERT INTO dw.dim_date
        SELECT date_key, full_date, year, month, month_name FROM LH_Fleet.gold.dim_date;

        MERGE dw.fact_trips AS t
        USING (SELECT trip_id, date_key, vehicle_key, driver_key, status, planned_minutes, actual_minutes, delay_minutes,
                      is_late, distance_km, toll_amount, speeding_events, max_speed_kmh, is_deleted, modified_at
               FROM LH_Fleet.gold.fact_trips WHERE modified_at > @old_wm) AS s
        ON t.trip_id = s.trip_id
        WHEN MATCHED THEN UPDATE SET date_key = s.date_key, vehicle_key = s.vehicle_key, driver_key = s.driver_key,
            status = s.status, planned_minutes = s.planned_minutes, actual_minutes = s.actual_minutes,
            delay_minutes = s.delay_minutes, is_late = s.is_late, distance_km = s.distance_km,
            toll_amount = s.toll_amount, speeding_events = s.speeding_events, max_speed_kmh = s.max_speed_kmh,
            is_deleted = s.is_deleted, modified_at = s.modified_at
        WHEN NOT MATCHED THEN INSERT
            (trip_id, date_key, vehicle_key, driver_key, status, planned_minutes, actual_minutes, delay_minutes,
             is_late, distance_km, toll_amount, speeding_events, max_speed_kmh, is_deleted, modified_at)
            VALUES (s.trip_id, s.date_key, s.vehicle_key, s.driver_key, s.status, s.planned_minutes, s.actual_minutes,
             s.delay_minutes, s.is_late, s.distance_km, s.toll_amount, s.speeding_events, s.max_speed_kmh,
             s.is_deleted, s.modified_at);
        SET @rows = @@ROWCOUNT;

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

-- STEP 6. View for reports (deleted trips are hidden)
CREATE OR ALTER VIEW dw.v_trips AS
SELECT d.full_date, d.month_name, v.depot, v.vehicle_type, v.reg_no, r.driver_name, r.phone,
       f.trip_id, f.status, f.distance_km, f.delay_minutes, f.is_late, f.speeding_events, f.max_speed_kmh, f.toll_amount
FROM dw.fact_trips f
JOIN dw.dim_date d    ON d.date_key = f.date_key
JOIN dw.dim_vehicle v ON v.vehicle_key = f.vehicle_key
JOIN dw.dim_driver r  ON r.driver_key = f.driver_key
WHERE f.is_deleted = 0;

-- STEP 7. Business question: which depot has the most late trips?
SELECT depot, COUNT(*) AS completed_trips, SUM(is_late) AS late_trips,
       CAST(100.0 * SUM(is_late) / COUNT(*) AS decimal(5,2)) AS late_pct,
       SUM(speeding_events) AS speeding_events
FROM dw.v_trips WHERE status = 'Completed'
GROUP BY depot ORDER BY late_pct DESC;
