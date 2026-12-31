-- STEP 1. Schemas (run each line alone)
CREATE SCHEMA dw;
CREATE SCHEMA sec;

-- STEP 2. Star schema tables and load log
CREATE TABLE dw.dim_depot (depot_key int NOT NULL, depot_name varchar(50));
CREATE TABLE dw.dim_vehicle (vehicle_key bigint NOT NULL, reg_no varchar(20), vehicle_type varchar(20), depot varchar(50));
CREATE TABLE dw.dim_driver (driver_key bigint NOT NULL, driver_name varchar(100), phone varchar(20), depot varchar(50));
CREATE TABLE dw.dim_date (date_key int NOT NULL, full_date date, year int, month int, month_name varchar(12));
CREATE TABLE dw.fact_trip (trip_id bigint NOT NULL, date_key int, vehicle_key bigint, driver_key bigint, depot varchar(50),
    status varchar(20), planned_minutes int, actual_minutes int, delay_minutes int, is_on_time bit,
    distance_km decimal(10,2), toll_amount decimal(10,2), modified_at datetime2(6));
CREATE TABLE dw.vehicle_speed (vehicle_key bigint NOT NULL, reg_no varchar(20), depot varchar(50), readings bigint,
    speeding_readings bigint, max_speed_kmh float, speeding_pct decimal(5,2));
CREATE TABLE dw.load_log (load_time datetime2(6), watermark datetime2(6), rows_changed bigint, rows_deleted bigint, status varchar(20));

-- STEP 3. Primary keys (not enforced)
ALTER TABLE dw.dim_depot   ADD CONSTRAINT pk_depot   PRIMARY KEY NONCLUSTERED (depot_key) NOT ENFORCED;
ALTER TABLE dw.dim_vehicle ADD CONSTRAINT pk_vehicle PRIMARY KEY NONCLUSTERED (vehicle_key) NOT ENFORCED;
ALTER TABLE dw.dim_driver  ADD CONSTRAINT pk_driver  PRIMARY KEY NONCLUSTERED (driver_key) NOT ENFORCED;
ALTER TABLE dw.dim_date    ADD CONSTRAINT pk_date    PRIMARY KEY NONCLUSTERED (date_key) NOT ENFORCED;
ALTER TABLE dw.fact_trip   ADD CONSTRAINT pk_trip    PRIMARY KEY NONCLUSTERED (trip_id) NOT ENFORCED;

-- STEP 4. Load procedure
CREATE OR ALTER PROCEDURE dw.usp_load_fleet
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @old_wm datetime2(6), @new_wm datetime2(6), @rows bigint, @deleted bigint;
    SELECT @old_wm = COALESCE(MAX(watermark), '1900-01-01') FROM dw.load_log WHERE status = 'Succeeded';
    SELECT @new_wm = COALESCE(MAX(modified_at), @old_wm) FROM LH_Fleet.gold.fact_trip;

    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM dw.dim_depot;
        INSERT INTO dw.dim_depot SELECT depot_key, depot_name FROM LH_Fleet.gold.dim_depot;

        DELETE FROM dw.dim_vehicle;
        INSERT INTO dw.dim_vehicle SELECT vehicle_key, reg_no, vehicle_type, depot FROM LH_Fleet.gold.dim_vehicle;

        DELETE FROM dw.dim_driver;
        INSERT INTO dw.dim_driver SELECT driver_key, driver_name, phone, depot FROM LH_Fleet.gold.dim_driver;

        DELETE FROM dw.dim_date;
        INSERT INTO dw.dim_date SELECT date_key, full_date, year, month, month_name FROM LH_Fleet.gold.dim_date;

        DELETE FROM dw.fact_trip
        WHERE trip_id NOT IN (SELECT trip_id FROM LH_Fleet.gold.fact_trip);
        SET @deleted = @@ROWCOUNT;

        MERGE dw.fact_trip AS t
        USING (SELECT trip_id, date_key, vehicle_key, driver_key, depot, status, planned_minutes, actual_minutes,
                      delay_minutes, is_on_time, distance_km, toll_amount, modified_at
               FROM LH_Fleet.gold.fact_trip WHERE modified_at > @old_wm) AS s
        ON t.trip_id = s.trip_id
        WHEN MATCHED THEN UPDATE SET date_key = s.date_key, vehicle_key = s.vehicle_key, driver_key = s.driver_key,
            depot = s.depot, status = s.status, planned_minutes = s.planned_minutes, actual_minutes = s.actual_minutes,
            delay_minutes = s.delay_minutes, is_on_time = s.is_on_time, distance_km = s.distance_km,
            toll_amount = s.toll_amount, modified_at = s.modified_at
        WHEN NOT MATCHED THEN INSERT
            (trip_id, date_key, vehicle_key, driver_key, depot, status, planned_minutes, actual_minutes,
             delay_minutes, is_on_time, distance_km, toll_amount, modified_at)
            VALUES (s.trip_id, s.date_key, s.vehicle_key, s.driver_key, s.depot, s.status, s.planned_minutes,
                    s.actual_minutes, s.delay_minutes, s.is_on_time, s.distance_km, s.toll_amount, s.modified_at);
        SET @rows = @@ROWCOUNT;

        DELETE FROM dw.vehicle_speed;
        INSERT INTO dw.vehicle_speed
        SELECT vehicle_key, reg_no, depot, readings, speeding_readings, max_speed_kmh, speeding_pct
        FROM LH_Fleet.gold.agg_vehicle_speed;

        INSERT INTO dw.load_log VALUES (SYSUTCDATETIME(), @new_wm, @rows, @deleted, 'Succeeded');
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;

-- STEP 5. Run and check
EXEC dw.usp_load_fleet;
SELECT * FROM dw.load_log ORDER BY load_time;

-- STEP 6. Reporting view
CREATE OR ALTER VIEW dw.v_trips AS
SELECT d.full_date, d.month_name, f.depot, v.reg_no, v.vehicle_type, dr.driver_name, dr.phone,
       f.trip_id, f.status, f.planned_minutes, f.actual_minutes, f.delay_minutes, f.is_on_time,
       f.distance_km, f.toll_amount
FROM dw.fact_trip f
JOIN dw.dim_date d     ON d.date_key = f.date_key
JOIN dw.dim_vehicle v  ON v.vehicle_key = f.vehicle_key
JOIN dw.dim_driver dr  ON dr.driver_key = f.driver_key;

-- STEP 7. Which depot has the lowest on-time percentage?
SELECT depot, COUNT(*) AS completed_trips,
       SUM(CAST(is_on_time AS int)) AS on_time_trips,
       CAST(100.0 * SUM(CAST(is_on_time AS int)) / COUNT(*) AS decimal(5,2)) AS on_time_pct
FROM dw.fact_trip
WHERE status = 'Completed'
GROUP BY depot
ORDER BY on_time_pct;

-- STEP 8. Top 3 drivers in each depot
WITH driver_stats AS (
    SELECT dr.depot, dr.driver_name, COUNT(*) AS completed_trips,
           CAST(100.0 * SUM(CAST(f.is_on_time AS int)) / COUNT(*) AS decimal(5,2)) AS on_time_pct,
           ROW_NUMBER() OVER (PARTITION BY dr.depot
               ORDER BY 1.0 * SUM(CAST(f.is_on_time AS int)) / COUNT(*) DESC, COUNT(*) DESC, dr.driver_key) AS rnk
    FROM dw.fact_trip f
    JOIN dw.dim_driver dr ON dr.driver_key = f.driver_key
    WHERE f.status = 'Completed'
    GROUP BY dr.depot, dr.driver_name, dr.driver_key
)
SELECT depot, driver_name, completed_trips, on_time_pct, rnk
FROM driver_stats
WHERE rnk <= 3
ORDER BY depot, rnk;

-- STEP 9. Which vehicles are speeding, and where are they based?
SELECT reg_no, depot, speeding_readings, max_speed_kmh, speeding_pct
FROM dw.vehicle_speed
WHERE speeding_readings > 0
ORDER BY speeding_readings DESC, reg_no;
