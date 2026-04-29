#!/usr/bin/env bash
# Deploy a single module by directory name.
# Usage: ./scripts/deploy-module.sh 03-core-platform
set -euo pipefail

MODULE="${1:-}"
if [ -z "$MODULE" ]; then
  echo "Usage: $0 <module-name>"
  echo "Modules:"
  ls -1 "$(dirname "$0")/../modules"
  exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/modules/$MODULE"
LOCATION="${AZURE_REGION:-eastus}"

if [ ! -d "$DIR" ]; then
  echo "✗ Module dir not found: $DIR"
  exit 1
fi

# Most modules are subscription-scope; the real-mg variant is MG-scope.
TEMPLATE="$DIR/main.bicep"
PARAMS="$DIR/main.bicepparam"
DEPLOY_NAME="alzlab-${MODULE}-$(date +%s)"

echo "── Deploying $MODULE → subscription scope ($LOCATION)"
if [ -f "$PARAMS" ]; then
  az deployment sub create \
    --name "$DEPLOY_NAME" \
    --location "$LOCATION" \
    --template-file "$TEMPLATE" \
    --parameters "$PARAMS"
else
  az deployment sub create \
    --name "$DEPLOY_NAME" \
    --location "$LOCATION" \
    --template-file "$TEMPLATE"
fi

echo "✓ Module $MODULE deployed."
