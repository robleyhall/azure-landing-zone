#!/usr/bin/env bash
set -euo pipefail
echo "── Module 01: Subscription Governance"
az group list --query "[?starts_with(name,'rg-alzlab-app01-')].[name,location]" -o table
echo
echo "Policy assignments:"
az policy assignment list --query "[?name=='audit-inherit-costcenter' || name=='deny-disallowed-locations'].[name,enforcementMode]" -o table
echo
echo "Try a denied region (should fail):"
az group create --name alzlab-deny-test-westeurope --location westeurope 2>&1 | tail -3 || true
az group delete --name alzlab-deny-test-westeurope --yes 2>/dev/null || true
