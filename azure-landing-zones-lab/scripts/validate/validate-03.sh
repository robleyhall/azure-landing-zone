#!/usr/bin/env bash
set -euo pipefail
echo "── Module 03: Core Platform"
rg=$(az group list --query "[?starts_with(name,'rg-alzlab-platform-')].name | [0]" -o tsv)
echo "Workspace:"
az monitor log-analytics workspace list -g "$rg" --query "[].[name,sku.name,retentionInDays]" -o table
echo
echo "Key Vault (RBAC mode):"
az keyvault list -g "$rg" --query "[].[name,properties.enableRbacAuthorization,properties.softDeleteRetentionInDays]" -o table
echo
echo "Defender for Cloud — VirtualMachines tier:"
az security pricing show --name VirtualMachines --query "[name,pricingTier]" -o tsv
