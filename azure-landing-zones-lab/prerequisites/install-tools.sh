#!/usr/bin/env bash
# Best-effort installer for the tools this lab needs.
# Detects platform; safe to re-run.
set -euo pipefail

have() { command -v "$1" >/dev/null 2>&1; }

install_mac() {
  if ! have brew; then
    echo "Homebrew not installed. Install from https://brew.sh first."
    exit 1
  fi
  for pkg in azure-cli jq curl; do
    if have "${pkg%-*}"; then
      echo "✓ $pkg already present"
    else
      brew install "$pkg"
    fi
  done
}

install_linux() {
  if have apt-get; then
    sudo apt-get update -qq
    sudo apt-get install -y curl jq
    if ! have az; then
      curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
    fi
  elif have dnf; then
    sudo dnf install -y curl jq
    if ! have az; then
      sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
      sudo dnf install -y https://packages.microsoft.com/config/rhel/9.0/packages-microsoft-prod.rpm || true
      sudo dnf install -y azure-cli
    fi
  else
    echo "Unsupported Linux distro — install az, jq, curl manually."
    exit 1
  fi
}

case "$(uname -s)" in
  Darwin) install_mac ;;
  Linux)  install_linux ;;
  *)      echo "Unsupported OS: $(uname -s)"; exit 1 ;;
esac

# Ensure Bicep extension installed
if have az; then
  az bicep install 2>/dev/null || az bicep upgrade
fi

echo "✅ Tooling install complete. Run ./prerequisites/check-prerequisites.sh next."
