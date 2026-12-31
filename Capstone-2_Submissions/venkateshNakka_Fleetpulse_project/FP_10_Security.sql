-- FleetPulse Security Verification

-- 1. Database Roles

SELECT name, type_desc

FROM sys.database_principals

WHERE type = 'R';

-- 2. Database Permissions

SELECT *

FROM sys.database_permissions;

-- 3. Row Level Security Verification

SELECT *

FROM sys.security_policies;

-- 4. Dynamic Data Masking Verification

SELECT *

FROM sys.masked_columns

WHERE is_masked = 1;

-- 5. Schema Verification

SELECT

    TABLE_SCHEMA,

    TABLE_NAME,

    COLUMN_NAME,

    DATA_TYPE

FROM INFORMATION_SCHEMA.COLUMNS

WHERE TABLE_SCHEMA = 'fleet'

ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- 6. Depot-wise Driver Count

SELECT depot, COUNT(*) AS driver_count

FROM fleet.dim_drivers

GROUP BY depot;

-- 7. Depot-wise Vehicle Count

SELECT depot, COUNT(*) AS vehicle_count

FROM fleet.dim_vehicles

GROUP BY depot;

GO

-- 8. View-based Security Demonstration

CREATE VIEW fleet.vw_chennai_drivers_secure

AS

SELECT

    driver_id,

    driver_name,

    'XXXXXXXXXX' AS phone,

    depot

FROM fleet.dim_drivers

WHERE depot = 'Chennai';

GO

-- 9. Security View Validation

SELECT *

FROM fleet.vw_chennai_drivers_secure;

SELECT COUNT(*) AS driver_count

FROM fleet.vw_chennai_drivers_secure;

-- Expected driver count: 20

-- Expected depot: Chennai

-- Phone numbers hidden in the view

-- Actual RLS and DDM not implemented
 