#!/usr/bin/env bash
set -euo pipefail
echo "── Module 05: Enterprise-Scale (hub-spoke)"
echo "VNets:"
az network vnet list --query "[?starts_with(name,'vnet-alzlab-')].[name,addressSpace.addressPrefixes[0],resourceGroup]" -o table
echo
echo "Subnets in hub:"
hub_rg=$(az group list --query "[?starts_with(name,'rg-alzlab-connectivity-')].name | [0]" -o tsv)
hub_vnet=$(az network vnet list -g "$hub_rg" --query "[0].name" -o tsv)
[ -n "$hub_vnet" ] && az network vnet subnet list -g "$hub_rg" --vnet-name "$hub_vnet" --query "[].[name,addressPrefix]" -o table
echo
echo "Peerings (both directions should be 'Connected'):"
spoke_rg=$(az group list --query "[?starts_with(name,'rg-alzlab-app-spoke-')].name | [0]" -o tsv)
spoke_vnet=$(az network vnet list -g "$spoke_rg" --query "[0].name" -o tsv)
az network vnet peering list -g "$hub_rg"   --vnet-name "$hub_vnet"   --query "[].[name,peeringState]" -o table
az network vnet peering list -g "$spoke_rg" --vnet-name "$spoke_vnet" --query "[].[name,peeringState]" -o table
echo
echo "Optional resources (will be empty unless enabled):"
az network firewall list --query "[?starts_with(name,'fw-alzlab-')].[name,sku.tier]" -o table
az network vnet-gateway list --query "[?starts_with(name,'vgw-alzlab-')].[name,sku.name]" -o table
