#!/bin/bash
# Deletes the demo resource group: Synapse workspace, SQL pool, Spark pool and storage. This cannot be undone.
az group delete --name "rg-day12-synapse"
