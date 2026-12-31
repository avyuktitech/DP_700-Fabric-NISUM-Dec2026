FleetPulse – Transport Data Engineering Project
Developed by: Venkatesh Nakka
Project Overview
FleetPulse is a transport data engineering project implemented using Microsoft Fabric to process driver, vehicle, trip and GPS telemetry data.
Technologies Used
Microsoft Fabric
Lakehouse
Warehouse
OneLake
PySpark
Spark SQL
Delta Lake
T-SQL
Architecture
Source Data → Bronze → Silver → Gold → Warehouse
Implementation
Sample data generation
Control table management
Bronze data ingestion
Silver data cleansing and transformation
Gold layer aggregations
Change Data Capture using Delta MERGE
Schema evolution
GPS telemetry processing
Data quality validation and quarantine
Warehouse implementation
OPTIMIZE with V-Order
Delta History and Time Travel
Depot-wise filtering and phone number hiding using SQL views
Validation Results
Validation
Result
Initial trip records
3000
Silver trip records after CDC
3480
Quarantined records
11
Clean Silver trip records
3469
Gold trip count
3469
Warehouse trip records
3469
Data validation checks
12/12 PASS
Optimization row count validation
PASS
Time Travel
Successful
Security view demonstration
Successful
Limitations
Security is demonstrated using SQL views. Native Row Level Security and Dynamic Data Masking are not implemented.
The optimization command executed successfully, but a measurable performance improvement was not established.
Conclusion
The project demonstrates end-to-end data engineering using Microsoft Fabric, including ingestion, transformation, incremental processing, data quality, warehouse integration and optimization validation.