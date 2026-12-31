-- FleetPulse warehouse setup
-- Open this file in the Fabric warehouse: New SQL query.
-- Run STEP 1 alone. Then run STEP 2, then STEP 3.
-- Gold tables must already exist in lakehouse Sampath_LH_FleetPulse.

-- STEP 1. Schema (run this line alone)
CREATE SCHEMA dw;

-- STEP 2. Warehouse tables that match the gold lakehouse tables, plus the load log
CREATE TABLE dw.fact_trip (
    trip_id bigint NOT NULL,
    vehicle_id bigint,
    reg_no varchar(20),
    vehicle_type varchar(20),
    depot varchar(20),
    driver_id bigint,
    driver_name varchar(50),
    driver_depot varchar(20),
    start_ts datetime2(6),
    planned_end_ts datetime2(6),
    actual_end_ts datetime2(6),
    distance_km decimal(18,2),
    toll_amount decimal(18,2),
    status varchar(20),
    delay_minutes decimal(18,2),
    is_on_time bit,
    dq_flag varchar(30),
    modified_at datetime2(6)
);

CREATE TABLE dw.depot_ontime (
    depot varchar(20) NOT NULL,
    completed_trips bigint,
    on_time_trips bigint,
    on_time_pct decimal(10,2),
    [rank] int
);

CREATE TABLE dw.driver_top3 (
    depot varchar(20) NOT NULL,
    driver_id bigint NOT NULL,
    driver_name varchar(50),
    completed_trips bigint,
    on_time_trips bigint,
    on_time_pct decimal(10,2),
    [rank] int
);

CREATE TABLE dw.speeding_vehicle (
    vehicle_id bigint NOT NULL,
    reg_no varchar(20),
    depot varchar(20),
    speeding_events bigint,
    max_speed_kmh decimal(10,2),
    last_event_ts datetime2(6)
);

CREATE TABLE dw.load_log (
    load_time datetime2(6),
    watermark datetime2(6),
    rows_changed bigint,
    status varchar(20)
);

-- STEP 3. Keys help the optimiser and Power BI. Fabric does not enforce them.
ALTER TABLE dw.fact_trip        ADD CONSTRAINT pk_fact_trip        PRIMARY KEY NONCLUSTERED (trip_id) NOT ENFORCED;
ALTER TABLE dw.depot_ontime     ADD CONSTRAINT pk_depot_ontime     PRIMARY KEY NONCLUSTERED (depot) NOT ENFORCED;
ALTER TABLE dw.driver_top3      ADD CONSTRAINT pk_driver_top3      PRIMARY KEY NONCLUSTERED (depot, driver_id) NOT ENFORCED;
ALTER TABLE dw.speeding_vehicle ADD CONSTRAINT pk_speeding_vehicle PRIMARY KEY NONCLUSTERED (vehicle_id) NOT ENFORCED;
