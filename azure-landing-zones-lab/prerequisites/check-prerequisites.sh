#!/usr/bin/env bash
# Validate that the local environment can deploy the Azure Landing Zones lab.
set -euo pipefail

PASS="✅"; FAIL="❌"; WARN="⚠️ "
errors=0

check_cmd() {
  local cmd="$1" min="${2:-}"
  if command -v "$cmd" >/dev/null 2>&1; then
    echo "$PASS $cmd installed ($(${cmd} --version 2>&1 | head -1 | tr -d '\r'))"
  else
    echo "$FAIL $cmd NOT installed${min:+ (need $min)}"
    errors=$((errors+1))
  fi
}

echo "── Tooling ──────────────────────────────────────────"
check_cmd az
check_cmd jq
check_cmd bash
check_cmd curl

echo
echo "── Azure CLI / Bicep ────────────────────────────────"
if az bicep version >/dev/null 2>&1; then
  echo "$PASS az bicep installed ($(az bicep version 2>&1 | head -1))"
else
  echo "$FAIL az bicep not installed — run: az bicep install"
  errors=$((errors+1))
fi

echo
echo "── Azure auth & subscription ────────────────────────"
if az account show >/dev/null 2>&1; then
  sub_name=$(az account show --query name -o tsv)
  sub_id=$(az account show --query id -o tsv)
  user=$(az account show --query user.name -o tsv)
  echo "$PASS Logged in as: $user"
  echo "$PASS Active subscription: $sub_name ($sub_id)"
else
  echo "$FAIL Not logged in. Run: az login"
  errors=$((errors+1))
fi

echo
echo "── Subscription role check ──────────────────────────"
if az account show >/dev/null 2>&1; then
  upn=$(az account show --query user.name -o tsv)
  sub_id=$(az account show --query id -o tsv)
  roles=$(az role assignment list --assignee "$upn" --scope "/subscriptions/$sub_id" \
            --query "[].roleDefinitionName" -o tsv 2>/dev/null | sort -u || true)
  if echo "$roles" | grep -qE '^(Owner|Contributor)$'; then
    echo "$PASS You have Owner or Contributor at subscription scope:"
    echo "$roles" | sed 's/^/    • /'
  else
    echo "$WARN Could not confirm Owner/Contributor at subscription scope."
    echo "    Roles found: ${roles:-<none visible>}"
    echo "    The default lab modules need Contributor minimum."
  fi
fi

echo
echo "── Region availability ──────────────────────────────"
region="${AZURE_REGION:-eastus}"
if az account list-locations --query "[?name=='$region'].name" -o tsv | grep -q "$region"; then
  echo "$PASS Region '$region' is available."
else
  echo "$FAIL Region '$region' not available — set AZURE_REGION env var."
  errors=$((errors+1))
fi

echo
echo "── Bicep file syntax ───────────────────────────────"
bicep_files=$(find "$(dirname "$0")/../modules" -name '*.bicep' 2>/dev/null || true)
if [ -n "$bicep_files" ]; then
  if echo "$bicep_files" | xargs -n1 az bicep build --file >/dev/null 2>/tmp/bicep-build.err; then
    echo "$PASS All Bicep files compile."
  else
    echo "$WARN Bicep compile issues (see /tmp/bicep-build.err)"
  fi
fi

echo
if [ $errors -eq 0 ]; then
  echo "$PASS Environment ready. You can run ./scripts/deploy-module.sh 00-foundation"
  exit 0
else
  echo "$FAIL $errors blocker(s) above — fix and re-run."
  exit 1
fi
