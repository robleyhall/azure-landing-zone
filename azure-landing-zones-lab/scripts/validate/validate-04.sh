#!/usr/bin/env bash
set -euo pipefail
echo "── Module 04: Start-Small Landing Zone"
echo "Resource groups (expect 4):"
az group list --query "[?starts_with(name,'rg-alzlab-') && (contains(name,'-identity-') || contains(name,'-network-') || contains(name,'-management-') || contains(name,'-app01-'))].[name,tags.Layer]" -o table
echo
echo "Starter policy assignments:"
az policy assignment list --query "[?name=='audit-secure-storage' || name=='audit-no-public-blob' || name=='audit-network-watcher'].[name,enforcementMode]" -o table
