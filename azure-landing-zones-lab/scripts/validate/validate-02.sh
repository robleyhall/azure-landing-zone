#!/usr/bin/env bash
set -euo pipefail
echo "── Module 02: MG / RBAC / Policy"
echo "Custom role:"
az role definition list --custom-role-only --query "[?starts_with(roleName,'ALZ Lab Operator')].[roleName,roleType]" -o table
echo
echo "Custom policy definition:"
az policy definition show --name deny-public-ip --query "[displayName,policyType,policyRule.then.effect]" -o tsv 2>/dev/null || echo "(not found)"
echo
echo "Assignment:"
az policy assignment show --name audit-public-ip --query "[name,enforcementMode]" -o tsv 2>/dev/null || echo "(not found)"
