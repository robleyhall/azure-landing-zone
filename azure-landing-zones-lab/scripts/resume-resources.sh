#!/usr/bin/env bash
# "Resume" expensive resources by redeploying module 05 with the flags on.
# This is the documented opposite of pause-resources.sh.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
echo "Redeploying module 05 with Firewall=ON and VPN Gateway=ON…"
echo "(Flip them back to false in main.bicepparam to pause again.)"
read -r -p "Continue? [y/N] " ans
[ "$ans" = "y" ] || [ "$ans" = "Y" ] || exit 0

# Use --parameters override rather than mutating the bicepparam file.
LOCATION="${AZURE_REGION:-eastus}"
DEPLOY_NAME="alzlab-05-resume-$(date +%s)"
TEMPLATE="$(dirname "$HERE")/modules/05-enterprise-scale-alz/main.bicep"
az deployment sub create \
  --name "$DEPLOY_NAME" \
  --location "$LOCATION" \
  --template-file "$TEMPLATE" \
  --parameters deployFirewall=true deployVpnGateway=true
echo "✓ Resumed."
