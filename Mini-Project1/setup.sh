#!/bin/bash
# Run in Azure Cloud Shell (Bash). It uses the Day 12 Synapse workspace.
set -e
RG="rg-day12-synapse"
WS=$(az synapse workspace list --resource-group "$RG" --query "[0].name" --output tsv)
ST=$(az storage account list --resource-group "$RG" --query "[?starts_with(name,'stday12')].name | [0]" --output tsv)
[ -n "$WS" ] && [ -n "$ST" ] || { echo "Day 12 workspace not found. Run the Day 12 deploy.sh first."; exit 1; }

az storage blob upload-batch --account-name "$ST" --destination raw --destination-path clinic \
   --source project1_careplus/data --auth-mode key --overwrite --output none

# Copies with the real storage name, ready to use
rm -rf ready && mkdir ready
for f in project1_careplus/synapse/*; do
  sed "s/__STORAGE__/$ST/g" "$f" > "ready/$(basename "$f")"
done
for nb in P1_01_Load_Clinic P1_02_Daily_Merge; do
  az synapse notebook create --workspace-name "$WS" --name "$nb" --file @"ready/$nb.ipynb" --spark-pool-name sparkday12 --output none \
    && echo "Uploaded: $nb" || echo "Upload failed: $nb. Import ready/$nb.ipynb by hand."
done
echo "Synapse workspace : $WS"
echo "Storage account   : $ST"
