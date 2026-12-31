-- STEP 1. Schemas (run each line alone)
CREATE SCHEMA dw;
CREATE SCHEMA sec;

-- STEP 2. Tables of the star schema and the load log
CREATE TABLE dw.dim_driver (driver_key bigint NOT NULL, driver_id bigint NOT NULL, driver_name varchar(100),
    phone varchar(30), depot varchar(50), valid_from datetime2(6), valid_to datetime2(6), is_current bit);
CREATE TABLE dw.dim_vehicle (vehicle_key bigint NOT NULL, vehicle_id bigint NOT NULL, reg_no varchar(30),
    vehicle_type varchar(30), depot varchar(50));
CREATE TABLE dw.dim_date (date_key int NOT NULL, full_date date, year int, month int);
CREATE TABLE dw.fact_trips (trip_id bigint NOT NULL, date_key int, vehicle_key bigint, driver_key bigint,
    depot varchar(50), status varchar(20), distance_km float, toll_amount float, is_on_time bit,
    max_speed_kmh float, speeding_events int);
CREATE TABLE dw.load_log (load_time datetime2(6), rows_changed bigint, status varchar(20));

-- STEP 3. Keys help the optimiser and Power BI. Fabric does not enforce them.
ALTER TABLE dw.dim_driver  ADD CONSTRAINT pk_driver  PRIMARY KEY NONCLUSTERED (driver_key) NOT ENFORCED;
ALTER TABLE dw.dim_vehicle ADD CONSTRAINT pk_vehicle PRIMARY KEY NONCLUSTERED (vehicle_key) NOT ENFORCED;
ALTER TABLE dw.dim_date    ADD CONSTRAINT pk_date    PRIMARY KEY NONCLUSTERED (date_key) NOT ENFORCED;

-- STEP 4. One procedure loads everything in one transaction
CREATE OR ALTER PROCEDURE dw.usp_load_trips
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @rows bigint;

    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM dw.dim_driver;
        INSERT INTO dw.dim_driver
        SELECT driver_key, driver_id, driver_name, phone, depot, valid_from, valid_to, is_current
        FROM LH_Fleet_Amarendra.gold.dim_driver;

        DELETE FROM dw.dim_vehicle;
        INSERT INTO dw.dim_vehicle
        SELECT vehicle_key, vehicle_id, reg_no, vehicle_type, depot
        FROM LH_Fleet_Amarendra.gold.dim_vehicle;

        DELETE FROM dw.dim_date;
        INSERT INTO dw.dim_date
        SELECT date_key, full_date, year, month
        FROM LH_Fleet_Amarendra.gold.dim_date;

        MERGE dw.fact_trips AS t
        USING (SELECT trip_id, date_key, vehicle_key, driver_key, depot, status,
                      distance_km, toll_amount, is_on_time, max_speed_kmh, speeding_events
               FROM LH_Fleet_Amarendra.gold.fact_trips) AS s
        ON t.trip_id = s.trip_id
        WHEN MATCHED THEN UPDATE SET date_key = s.date_key, vehicle_key = s.vehicle_key,
            driver_key = s.driver_key, depot = s.depot, status = s.status,
            distance_km = s.distance_km, toll_amount = s.toll_amount, is_on_time = s.is_on_time,
            max_speed_kmh = s.max_speed_kmh, speeding_events = s.speeding_events
        WHEN NOT MATCHED BY TARGET THEN INSERT
            (trip_id, date_key, vehicle_key, driver_key, depot, status, distance_km,
             toll_amount, is_on_time, max_speed_kmh, speeding_events)
            VALUES (s.trip_id, s.date_key, s.vehicle_key, s.driver_key, s.depot, s.status,
                    s.distance_km, s.toll_amount, s.is_on_time, s.max_speed_kmh, s.speeding_events)
        WHEN NOT MATCHED BY SOURCE THEN DELETE;
        SET @rows = @@ROWCOUNT;

        INSERT INTO dw.load_log VALUES (SYSUTCDATETIME(), @rows, 'Succeeded');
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

-- STEP 6. View for reports
CREATE OR ALTER VIEW dw.v_trips AS
SELECT dt.full_date, v.depot, v.reg_no, v.vehicle_type, d.driver_name, d.phone,
       f.trip_id, f.status, f.distance_km, f.toll_amount, f.is_on_time,
       f.max_speed_kmh, f.speeding_events
FROM dw.fact_trips f
JOIN dw.dim_date dt   ON dt.date_key = f.date_key
JOIN dw.dim_vehicle v ON v.vehicle_key = f.vehicle_key
JOIN dw.dim_driver d  ON d.driver_key = f.driver_key;

-- STEP 7. Business question: on-time percentage by depot
SELECT depot, COUNT(*) AS completed_trips,
       ROUND(100.0 * SUM(CASE WHEN is_on_time = 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS on_time_pct
FROM dw.v_trips WHERE status = 'Completed'
GROUP BY depot ORDER BY on_time_pct ASC;
