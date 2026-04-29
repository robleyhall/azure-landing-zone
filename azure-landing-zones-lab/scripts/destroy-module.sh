#!/usr/bin/env bash
# Destroy a single module by deleting its resource groups.
# Module-level deletes by RG are simpler than rolling back a deployment.
# Usage: ./scripts/destroy-module.sh 03-core-platform
set -euo pipefail
MODULE="${1:-}"
[ -n "$MODULE" ] || { echo "Usage: $0 <module>"; exit 1; }

# Map module → RG-name pattern
declare -A patterns=(
  ["00-foundation"]="rg-alzlab-foundation-"
  ["01-subscription-governance"]="rg-alzlab-app01-"
  ["02-mg-rbac-policy"]="rg-alzlab-governance-"
  ["03-core-platform"]="rg-alzlab-platform-"
  ["04-start-small-alz"]="rg-alzlab-(identity|network|management|app01)-"
  ["05-enterprise-scale-alz"]="rg-alzlab-(connectivity|app-spoke)-"
)

pattern="${patterns[$MODULE]:-}"
[ -n "$pattern" ] || { echo "✗ Unknown module: $MODULE"; exit 1; }

echo "── Destroying RGs matching: $pattern"
mapfile -t rgs < <(az group list --query "[?starts_with(name,'rg-alzlab-')].name" -o tsv | grep -E "$pattern" || true)
if [ ${#rgs[@]} -eq 0 ]; then
  echo "  (no matching RGs)"
  exit 0
fi
for rg in "${rgs[@]}"; do
  echo "  Deleting $rg"
  az group delete --name "$rg" --yes --no-wait
done
echo "✓ Delete requests submitted (running async)."

# Module-specific subscription-scope cleanup
case "$MODULE" in
  01-subscription-governance)
    az policy assignment delete --name audit-inherit-costcenter 2>/dev/null || true
    az policy assignment delete --name deny-disallowed-locations 2>/dev/null || true
    ;;
  02-mg-rbac-policy)
    az policy assignment delete --name audit-public-ip 2>/dev/null || true
    az policy definition delete  --name deny-public-ip 2>/dev/null || true
    # custom role removal handled in destroy-all.sh / CLEANUP.md
    ;;
  03-core-platform)
    az security pricing create --name VirtualMachines --tier Free 2>/dev/null || true
    ;;
  04-start-small-alz)
    az policy assignment delete --name audit-secure-storage 2>/dev/null || true
    az policy assignment delete --name audit-no-public-blob 2>/dev/null || true
    az policy assignment delete --name audit-network-watcher 2>/dev/null || true
    ;;
esac
