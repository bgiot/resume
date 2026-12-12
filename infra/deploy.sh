#!/usr/bin/env bash
# Creates the Azure resources and wires the deployment token into GitHub.
# Prereqs: az CLI (logged in: `az login`), gh CLI (logged in: `gh auth login`).
#
# Usage:
#   ./infra/deploy.sh                      # step 1: create the Static Web App
#   ./infra/deploy.sh bertrand.giot.be     # step 2: bind the custom domain (after DNS CNAME is live)
set -euo pipefail

RG="${RG:-rg-resume}"
LOCATION="${LOCATION:-westeurope}"          # resource group location
SWA_LOCATION="${SWA_LOCATION:-eastus2}"    # Static Web App region (westeurope is full for new customers)
NAME="${NAME:-swa-resume}"
REPO="${REPO:-bgiot/resume}"
DOMAIN="${1:-}"

cd "$(dirname "$0")"

echo ">> Ensuring resource group $RG in $LOCATION"
az group create --name "$RG" --location "$LOCATION" --output none

echo ">> Deploying Bicep (customDomain='${DOMAIN}')"
HOST=$(az deployment group create \
  --resource-group "$RG" \
  --name "resume-swa-$(date +%Y%m%d%H%M%S)" \
  --template-file main.bicep \
  --parameters name="$NAME" location="$SWA_LOCATION" customDomain="$DOMAIN" \
  --query properties.outputs.defaultHostname.value -o tsv)

echo ">> Default host name: https://$HOST"

if [[ -z "$DOMAIN" ]]; then
  echo ">> Storing deployment token as GitHub secret AZURE_STATIC_WEB_APPS_API_TOKEN on $REPO"
  az staticwebapp secrets list --name "$NAME" --resource-group "$RG" \
    --query properties.apiKey -o tsv \
  | gh secret set AZURE_STATIC_WEB_APPS_API_TOKEN --repo "$REPO"

  cat <<EOF

Next steps:
  1. Push to master (or run the workflow manually) and check https://$HOST
  2. At OVH, in the DNS zone of giot.be, replace the 'bertrand' record with:
       bertrand  CNAME  $HOST.
  3. When 'dig +short bertrand.giot.be CNAME' returns $HOST, run:
       ./infra/deploy.sh bertrand.giot.be
EOF
else
  echo ">> Custom domain $DOMAIN bound. Azure issues the free TLS certificate within a few minutes."
  az staticwebapp hostname show --name "$NAME" --resource-group "$RG" --hostname "$DOMAIN" \
    --query "{domain:domainName, status:status}" -o table || true
fi
