#!/bin/bash
# Run in Azure Cloud Shell (Bash), inside the folder Day12_Synapse_Migration_Labs
# COST: the dedicated SQL pool is billed for every hour it is online. Pause it when you do not use it.
set -e
RG="rg-day12-synapse"
LOC="centralindia"
SUFFIX=$RANDOM$RANDOM
WS="syn-day12-$SUFFIX"
ST="stday12$SUFFIX"
read -s -p "Choose a password for the SQL admin (12+ characters, upper, lower, number, symbol): " SQLPWD; echo

az group create --name "$RG" --location "$LOC" --output none
az storage account create --name "$ST" --resource-group "$RG" --location "$LOC" --sku Standard_LRS \
   --kind StorageV2 --hns true --min-tls-version TLS1_2 --allow-blob-public-access false --output none
for c in synapse raw curated; do
  az storage container create --name "$c" --account-name "$ST" --auth-mode key --output none
done
az storage blob upload-batch --account-name "$ST" --destination raw --destination-path sales --source data --auth-mode key --output none

echo "Creating the Synapse workspace (some minutes)..."
az synapse workspace create --name "$WS" --resource-group "$RG" --location "$LOC" --storage-account "$ST" \
   --file-system synapse --sql-admin-login-user sqladminuser --sql-admin-login-password "$SQLPWD" --output none
# Lets Azure services (Cloud Shell, Fabric) connect. Add your own IP address later in the portal.
az synapse workspace firewall-rule create --name AllowAllWindowsAzureIps --workspace-name "$WS" --resource-group "$RG" \
   --start-ip-address 0.0.0.0 --end-ip-address 0.0.0.0 --output none

# You and the workspace need access to the files
ME=$(az ad signed-in-user show --query id --output tsv)
MSI=$(az synapse workspace show --name "$WS" --resource-group "$RG" --query identity.principalId --output tsv)
SCOPE=$(az storage account show --name "$ST" --resource-group "$RG" --query id --output tsv)
az role assignment create --assignee-object-id "$ME"  --assignee-principal-type User --role "Storage Blob Data Contributor" --scope "$SCOPE" --output none
az role assignment create --assignee-object-id "$MSI" --assignee-principal-type ServicePrincipal --role "Storage Blob Data Contributor" --scope "$SCOPE" --output none

echo "Creating the Spark pool and the dedicated SQL pool..."
az synapse spark pool create --name sparkday12 --workspace-name "$WS" --resource-group "$RG" --spark-version 3.5 \
   --node-count 3 --node-size Small --enable-auto-pause true --delay 10 --output none
az synapse sql pool create --name dwday12 --workspace-name "$WS" --resource-group "$RG" --performance-level DW100c --output none

mkdir -p tmp
for nb in NB01_Clean_Sales NB02_Read_SQL_Pool; do
  sed "s/__STORAGE__/$ST/g" "notebooks_synapse/$nb.ipynb" > "tmp/$nb.ipynb"
  az synapse notebook create --workspace-name "$WS" --name "$nb" --file @"tmp/$nb.ipynb" --spark-pool-name sparkday12 --output none
done

echo "Synapse workspace : $WS"
echo "Storage account   : $ST"
echo "SQL endpoint      : $WS.sql.azuresynapse.net   database: dwday12"
echo "Open https://web.azuresynapse.net and select this workspace."
