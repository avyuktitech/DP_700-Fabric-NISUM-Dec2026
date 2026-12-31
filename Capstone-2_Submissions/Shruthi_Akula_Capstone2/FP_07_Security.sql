CREATE FUNCTION dbo.fn_depot_access
(@depot VARCHAR(100))
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
SELECT 1 AS access_allowed
WHERE USER_NAME() = 'managerfleet@example.com'
AND @depot = 'Mumbai';

GO

-- Apply Row Level Security

CREATE SECURITY POLICY dbo.DepotSecurityPolicy
ADD FILTER PREDICATE dbo.fn_depot_access(depot)
ON dbo.fp_gold_trips
WITH (STATE = ON);


GO

-- Validate depot access


SELECT depot, COUNT(*) AS total_trips
FROM dbo.fp_gold_trips
GROUP BY depot;