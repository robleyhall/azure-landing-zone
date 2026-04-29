#!/usr/bin/env bash
# Pause expensive resources without destroying them.
# Currently: Azure Firewall (delete & recreate is the official cost-pause path)
# and VPN Gateway (no off switch — must be deleted to stop billing).
set -euo pipefail
echo "⚠️  Azure Firewall and VPN Gateway have no 'pause' API."
echo "    To stop billing, delete them and redeploy by re-running module 05"
echo "    with deployFirewall/deployVpnGateway = false in main.bicepparam."
echo
echo "Currently-deployed expensive resources:"
az network firewall list --query "[?starts_with(name,'fw-alzlab-')].[name,resourceGroup]" -o table
az network vnet-gateway list --query "[?starts_with(name,'vgw-alzlab-')].[name,resourceGroup]" -o table
echo
read -r -p "Delete them now? [y/N] " ans
case "$ans" in
  y|Y)
    az network firewall list --query "[?starts_with(name,'fw-alzlab-')].[name,resourceGroup]" -o tsv \
      | while read -r name rg; do az network firewall delete -n "$name" -g "$rg"; done
    az network vnet-gateway list --query "[?starts_with(name,'vgw-alzlab-')].[name,resourceGroup]" -o tsv \
      | while read -r name rg; do az network vnet-gateway delete -n "$name" -g "$rg" --no-wait; done
    echo "✓ Deletes submitted."
    ;;
  *)
    echo "No changes made."
    ;;
esac
