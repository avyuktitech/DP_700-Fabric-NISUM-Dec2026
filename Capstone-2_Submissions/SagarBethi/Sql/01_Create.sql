-- 01 | Run in FleetPulse_WH. Existing tables are left unchanged.

IF OBJECT_ID('dbo.DimDepot', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimDepot (
        [depot_id] varchar(128) NOT NULL,
        [city] varchar(256) NOT NULL
    );
END;

IF OBJECT_ID('dbo.DimDriver', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimDriver (
        [driver_id] varchar(128) NOT NULL,
        [driver_name] varchar(256) NOT NULL,
        [depot_id] varchar(128) NOT NULL
    );
END;

IF OBJECT_ID('dbo.DimVehicle', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimVehicle (
        [vehicle_id] varchar(128) NOT NULL,
        [depot_id] varchar(128) NOT NULL
    );
END;

IF OBJECT_ID('dbo.DimDate', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimDate (
        [date_key] int NOT NULL,
        [calendar_date] date NOT NULL,
        [calendar_year] int NOT NULL,
        [calendar_quarter] int NOT NULL,
        [month_number] int NOT NULL,
        [day_of_month] int NOT NULL
    );
END;

IF OBJECT_ID('dbo.FactTrips', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.FactTrips (
        [trip_id] varchar(128) NOT NULL,
        [vehicle_id] varchar(128) NOT NULL,
        [driver_id] varchar(128) NOT NULL,
        [depot_id] varchar(128) NOT NULL,
        [scheduled_date_key] int NOT NULL,
        [scheduled_ts] datetime2(6) NOT NULL,
        [actual_ts] datetime2(6) NULL,
        [status] varchar(64) NOT NULL,
        [on_time] bit NULL,
        [delay_minutes] decimal(18,4) NULL
    );
END;

IF OBJECT_ID('dbo.FactGPS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.FactGPS (
        [event_id] varchar(128) NOT NULL,
        [vehicle_id] varchar(128) NULL,
        [depot_id] varchar(128) NULL,
        [event_date_key] int NOT NULL,
        [event_ts] datetime2(6) NOT NULL,
        [speed_kmh] float NOT NULL,
        [is_speeding] bit NOT NULL
    );
END;

IF OBJECT_ID('dbo.AggDepotPerformance', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.AggDepotPerformance (
        [depot_id] varchar(128) NOT NULL,
        [city] varchar(256) NOT NULL,
        [completed] bigint NOT NULL,
        [on_time_count] bigint NULL,
        [on_time_pct] decimal(12,6) NULL,
        [avg_delay_minutes] decimal(18,4) NULL
    );
END;

IF OBJECT_ID('dbo.AggDriverPerformance', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.AggDriverPerformance (
        [depot_id] varchar(128) NOT NULL,
        [driver_id] varchar(128) NOT NULL,
        [driver_name] varchar(256) NOT NULL,
        [completed] bigint NOT NULL,
        [on_time_pct] decimal(12,6) NOT NULL,
        [driver_rank] bigint NOT NULL
    );
END;

IF OBJECT_ID('dbo.UserAccess', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.UserAccess (
        [email] varchar(320) NOT NULL,
        [depot_id] varchar(128) NOT NULL
    );
END;
