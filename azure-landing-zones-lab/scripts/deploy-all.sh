#!/usr/bin/env bash
# Deploy every module in dependency order.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
for m in 00-foundation 01-subscription-governance 02-mg-rbac-policy 03-core-platform 04-start-small-alz 05-enterprise-scale-alz; do
  "$HERE/deploy-module.sh" "$m"
done
echo "✓ All modules deployed."
