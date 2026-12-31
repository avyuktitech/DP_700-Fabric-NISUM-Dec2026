CREATE SCHEMA gold;
GO
CREATE TABLE gold.fact_trip     AS SELECT * FROM LH_Fleet.gold.fact_trip;
CREATE TABLE gold.fact_speeding AS SELECT * FROM LH_Fleet.gold.fact_speeding;
CREATE TABLE gold.dim_vehicle   AS SELECT * FROM LH_Fleet.gold.dim_vehicle;
CREATE TABLE gold.dim_driver    AS SELECT * FROM LH_Fleet.gold.dim_driver;
GO
CREATE SCHEMA sec;
GO
CREATE TABLE sec.depot_access (user_email VARCHAR(200), depot VARCHAR(20));
INSERT INTO sec.depot_access VALUES ('smans@nisum.com', 'Delhi'), ('smanideep@nisum.com', 'ALL');
GO
CREATE FUNCTION sec.fn_depot_filter(@depot AS VARCHAR(20))
RETURNS TABLE WITH SCHEMABINDING AS
RETURN SELECT 1 AS allowed FROM sec.depot_access a
       WHERE a.user_email = USER_NAME() AND (a.depot = @depot OR a.depot = 'ALL');
GO
CREATE SECURITY POLICY sec.DepotPolicy
  ADD FILTER PREDICATE sec.fn_depot_filter(depot) ON gold.fact_trip,
  ADD FILTER PREDICATE sec.fn_depot_filter(depot) ON gold.fact_speeding
WITH (STATE = ON);