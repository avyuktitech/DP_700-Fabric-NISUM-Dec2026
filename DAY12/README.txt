Day 12 - Synapse to Fabric migration labs
deploy.sh             creates the demo Synapse workspace (run in Cloud Shell, Bash)
sql_pool.sh           pause or resume the dedicated SQL pool (saves money)
cleanup.sh            deletes the demo resource group after the class
scan_notebooks.py     finds Synapse-only code in notebooks
data/                 two CSV files with sales
notebooks_synapse/    the old notebooks (deploy.sh uploads them)
notebooks_fabric/     the refactored notebooks and the reconciliation notebook
sql/                  source tables, metrics, fix and reconciliation
