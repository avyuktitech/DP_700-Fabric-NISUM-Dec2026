-- 1: Which depot has the lowest on-time percentage?
SELECT
    depot,
    COUNT_BIG(*) AS TotalCompletedTrips,
    SUM(CAST(on_time_flag AS BIGINT)) AS OnTimeTrips,
    CAST(
        100.0 * SUM(CAST(on_time_flag AS BIGINT))
        / NULLIF(COUNT_BIG(*), 0)
        AS DECIMAL(5,2)
    ) AS OnTimePercentage
FROM dbo.FactTrip
WHERE status = 'Completed'
GROUP BY depot
ORDER BY OnTimePercentage ASC;

-- 2. Top 3 drivers in each depot
WITH DriverPerformance AS
(
    SELECT
        f.depot,
        f.driver_id,
        d.driver_name,
        COUNT_BIG(*) AS CompletedTrips,
        SUM(CAST(f.on_time_flag AS BIGINT)) AS OnTimeTrips,
        CAST(
            100.0 * SUM(CAST(f.on_time_flag AS BIGINT))
            / NULLIF(COUNT_BIG(*), 0)
            AS DECIMAL(5,2)
        ) AS OnTimePercentage
    FROM dbo.FactTrip AS f
    INNER JOIN dbo.DimDriver AS d
        ON f.driver_id = d.driver_id
    WHERE f.status = 'Completed'
    GROUP BY
        f.depot,
        f.driver_id,
        d.driver_name
),
RankedDrivers AS
(
    SELECT *,
        ROW_NUMBER() OVER
        (
            PARTITION BY depot
            ORDER BY OnTimePercentage DESC, CompletedTrips DESC
        ) AS DriverRank
    FROM DriverPerformance
)
SELECT
    depot,
    DriverRank,
    driver_id,
    driver_name,
    CompletedTrips,
    OnTimeTrips,
    OnTimePercentage
FROM RankedDrivers
WHERE DriverRank <= 3
ORDER BY depot, DriverRank;

-- 3. Vehicles speeding and their home depot (threshold > 80 km/h)
SELECT
    v.depot,
    g.vehicle_id,
    v.reg_no,
    v.vehicle_type,
    COUNT_BIG(*) AS SpeedingEvents,
    MAX(g.speed_kmh) AS MaximumSpeed,
    AVG(g.speed_kmh) AS AverageSpeed
FROM dbo.FactGPSEvent AS g
INNER JOIN dbo.DimVehicle AS v
    ON g.vehicle_id = v.vehicle_id
WHERE g.speed_kmh > 80
GROUP BY
    v.depot,
    g.vehicle_id,
    v.reg_no,
    v.vehicle_type
ORDER BY
    SpeedingEvents DESC,
    MaximumSpeed DESC;

-- 4. Depot-scoped row-level security (create one role per depot).
CREATE SCHEMA Security;
-- Create a user-to-depot mapping table and populate with Entra user UPNs.
CREATE TABLE Security.UserDepotAccess
(
    UserName VARCHAR(200) NOT NULL,
    Depot VARCHAR(50) NOT NULL
);

--  Insert manager access
--Replace the sample email addresses with the actual Fabric login addresses of your depot managers.
INSERT INTO Security.UserDepotAccess
    (UserName, Depot)
VALUES
    ('mumbai.manager@yourcompany.com', 'Mumbai'),
    ('delhi.manager@yourcompany.com', 'Delhi'),
    ('bengaluru.manager@yourcompany.com', 'Bengaluru'),
    ('chennai.manager@yourcompany.com', 'Chennai');

--Create the security predicate function
CREATE FUNCTION Security.fn_DepotAccess
(
    @Depot VARCHAR(50)
)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
(
    SELECT 1 AS AccessResult
    FROM Security.UserDepotAccess AS A
    WHERE A.UserName = USER_NAME()
      AND A.Depot = @Depot
);

--Create the security policy
CREATE SECURITY POLICY Security.DepotSecurityPolicy

ADD FILTER PREDICATE
    Security.fn_DepotAccess(depot)
    ON dbo.FactTrip

WITH (STATE = ON);

--Test the RLS
--Log in or test using a depot manager's actual database identity, then execute:
SELECT
    depot,
    COUNT_BIG(*) AS TotalTrips
FROM dbo.FactTrip
GROUP BY depot;
