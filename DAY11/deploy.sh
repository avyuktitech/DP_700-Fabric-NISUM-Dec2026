#!/bin/bash
# Run in Azure Cloud Shell (Bash), inside the folder Day11_ADF_Migration_Labs
set -e
RG="rg-day11-adf"
LOC="centralindia"              # best: same region as your Fabric capacity
SUFFIX=$RANDOM$RANDOM
ADF="adf-day11-$SUFFIX"
ST="stday11$SUFFIX"

az group create --name "$RG" --location "$LOC" --output none
az deployment group create --resource-group "$RG" --template-file day11_adf.json \
   --parameters factoryName="$ADF" storageName="$ST" --output none
az storage blob upload-batch --account-name "$ST" --destination landing --destination-path claims \
   --source data --auth-mode key --output none

echo "Data factory : $ADF"
echo "Storage      : $ST"
echo "Open https://adf.azure.com and select this data factory."
