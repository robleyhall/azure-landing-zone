# Module 04 — Start-Small Landing Zone

The modern equivalent of what Savill demos at **22:00** ("Deploying small-scale
landing zones") using the **CAF Foundation Blueprint**. Blueprints are
[retiring 2026-07-11](https://learn.microsoft.com/en-us/azure/governance/blueprints/overview),
so this module reproduces the same outcome with Bicep.

## What gets deployed

Four resource groups (the canonical ALZ-lite layout):

| RG | Purpose |
|---|---|
| `rg-{prefix}-identity-{suffix}` | Identity workloads (DCs, AAD DS) |
| `rg-{prefix}-network-{suffix}` | Networking — used by module 05 |
| `rg-{prefix}-management-{suffix}` | Monitoring & automation |
| `rg-{prefix}-app01-{suffix}` | First application landing zone |

Plus a **starter policy bundle** (audit-only):

- Storage accounts require HTTPS
- Storage disallows public blob access
- Network Watcher present per region

## Deploy

```bash
../../scripts/deploy-module.sh 04-start-small-alz
```

## Verify

```bash
# Confirm all four RGs
az group list --query "[?starts_with(name,'rg-alzlab-')].[name,location]" -o table

# Confirm the starter policy assignments
az policy assignment list --query "[?starts_with(name,'audit-')].[name,enforcementMode]" -o table
```

## 📖 Deep dive: What the CAF Blueprint *used* to do

The retired Foundation Blueprint stamped down: cost-center tag inheritance
(module 01), Defender for Cloud (module 03), allowed locations (module 01),
secure-storage policies (this module), shared-services RGs (this module),
and a Key Vault + Log Analytics workspace (module 03). That's why our
modules 1–4 collectively reproduce its outcome.

Modern alternative: [ALZ Bicep accelerator](https://github.com/Azure/ALZ-Bicep).

## Cost

$0 — empty RGs and Policy assignments are free.
