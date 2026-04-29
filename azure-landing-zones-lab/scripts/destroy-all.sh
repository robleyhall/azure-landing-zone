#!/usr/bin/env bash
# Tear down everything the lab created. Run modules in REVERSE order.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"

for m in 05-enterprise-scale-alz 04-start-small-alz 03-core-platform 02-mg-rbac-policy 01-subscription-governance 00-foundation; do
  "$HERE/destroy-module.sh" "$m" || true
done

echo
echo "── Removing custom role definitions"
az role definition list --custom-role-only --query "[?starts_with(roleName,'ALZ Lab Operator')].name" -o tsv \
  | while read -r role; do
      [ -n "$role" ] && az role definition delete --name "$role" || true
    done

echo
echo "── Soft-deleted Key Vaults still consuming the name"
az keyvault list-deleted --query "[?starts_with(name,'kv-alzlab-')].[name,properties.deletionDate]" -o table
echo "(Run: az keyvault purge -n <name>  to release reserved names.)"
echo
echo "✓ Teardown complete. See CLEANUP.md for residual checks."
