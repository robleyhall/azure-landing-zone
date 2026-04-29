#!/usr/bin/env bash
set -euo pipefail
echo "── Module 00: Foundation"
az group list --query "[?starts_with(name,'rg-alzlab-foundation-')].[name,location,tags.Lab]" -o table
