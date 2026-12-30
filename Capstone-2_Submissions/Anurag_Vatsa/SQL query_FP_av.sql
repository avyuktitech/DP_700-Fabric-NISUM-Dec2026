SELECT * FROM dbo.fp_access;

SELECT *
FROM dbo.fp_access
WHERE upn = USER_NAME();

SELECT *
FROM dbo.fp_access
WHERE upn = USER_NAME();

CREATE FUNCTION dbo.fn_depot_security
(
    @depot VARCHAR(100)
)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
(
    SELECT 1 AS access_allowed
    FROM dbo.fp_access AS a
    WHERE a.depot = @depot
      AND a.upn = USER_NAME()
);

CREATE SECURITY POLICY dbo.FleetPulseSecurityPolicy

ADD FILTER PREDICATE
dbo.fn_depot_security(depot)
ON dbo.fp_gold_trips,

ADD FILTER PREDICATE
dbo.fn_depot_security(depot)
ON dbo.fp_gold_depots,

ADD FILTER PREDICATE
dbo.fn_depot_security(depot)
ON dbo.fp_gold_top3,

ADD FILTER PREDICATE
dbo.fn_depot_security(depot)
ON dbo.fp_gold_speed

WITH (STATE = ON);

SELECT
    depot,
    COUNT(*) AS total_trips
FROM dbo.fp_gold_trips
GROUP BY depot;