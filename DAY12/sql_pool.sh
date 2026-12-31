#!/bin/bash
# Usage: bash sql_pool.sh pause      or      bash sql_pool.sh resume
set -e
RG="rg-day12-synapse"
[ "$1" = "pause" ] || [ "$1" = "resume" ] || { echo "Use: pause or resume"; exit 1; }
WS=$(az synapse workspace list --resource-group "$RG" --query "[0].name" --output tsv)
az synapse sql pool "$1" --name dwday12 --workspace-name "$WS" --resource-group "$RG" --output none
az synapse sql pool show --name dwday12 --workspace-name "$WS" --resource-group "$RG" --query status --output tsv
