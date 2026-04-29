#!/usr/bin/env bash
# Quick-and-dirty cost summary by querying Cost Management for current MTD.
set -euo pipefail
sub_id=$(az account show --query id -o tsv)
echo "── Month-to-date cost for subscription $sub_id"
echo "(Cost Management can lag 24h; this is approximate.)"
az consumption usage list \
  --start-date "$(date -v1d +%Y-%m-%d 2>/dev/null || date -d "$(date +%Y-%m-01)" +%Y-%m-%d)" \
  --end-date "$(date +%Y-%m-%d)" \
  --query "[?contains(instanceName,'alzlab')] | [].[instanceName,pretaxCost]" -o table 2>/dev/null \
  || echo "  (consumption API requires EA / MCA; for PAYG see Cost Management portal)"

echo
echo "── Currently-running expensive resources"
az network firewall list --query "[?starts_with(name,'fw-alzlab-')].[name,resourceGroup,location]" -o table
az network vnet-gateway list --query "[?starts_with(name,'vgw-alzlab-')].[name,resourceGroup,gatewayType]" -o table
