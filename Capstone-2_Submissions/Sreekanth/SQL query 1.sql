--1 LH_FleetPulse_Logistics through Explorer → + Warehouses.
SELECT
    TABLE_SCHEMA,
    TABLE_NAME
FROM LH_FleetPulse_Logistics.INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_SCHEMA, TABLE_NAME;

--2. Load the Lakehouse data into the Warehouse
CREATE TABLE dbo.DimVehicle
AS
SELECT
    vehicle_id,
    reg_no,
    vehicle_type,
    depot
FROM LH_FleetPulse_Logistics.silver.vehicles;

--3 Create DimDriver
CREATE TABLE dbo.DimDriver
AS
SELECT
    driver_id,
    driver_name,
    phone,
    depot
FROM LH_FleetPulse_Logistics.silver.drivers;

--4 Create FactTrip

CREATE TABLE dbo.FactTrip
AS
SELECT
    t.trip_id,
    t.vehicle_id,
    t.driver_id,
    v.depot,
    t.start_ts,
    t.planned_end_ts,
    t.actual_end_ts,
    t.distance_km,
    t.status,
    CASE
        WHEN t.status = 'Completed'
         AND TRY_CAST(t.actual_end_ts AS DATETIME2)
             <= TRY_CAST(t.planned_end_ts AS DATETIME2)
        THEN 1
        ELSE 0
    END AS on_time_flag
FROM LH_FleetPulse_Logistics.silver.trips AS t
INNER JOIN LH_FleetPulse_Logistics.silver.vehicles AS v
    ON t.vehicle_id = v.vehicle_id;

-- 5 Create FactGPSEvent
CREATE TABLE dbo.FactGPSEvent
AS
SELECT
    event_id,
    trip_id,
    vehicle_id,
    event_ts,
    speed_kmh
FROM LH_FleetPulse_Logistics.silver.gps_events;

--6 Verify that the data is stored in the Warehouse

SELECT 'DimVehicle' AS TableName, COUNT_BIG(*) AS TotalRows
FROM dbo.DimVehicle

UNION ALL

SELECT 'DimDriver', COUNT_BIG(*)
FROM dbo.DimDriver

UNION ALL

SELECT 'FactTrip', COUNT_BIG(*)
FROM dbo.FactTrip

UNION ALL

SELECT 'FactGPSEvent', COUNT_BIG(*)
FROM dbo.FactGPSEvent;