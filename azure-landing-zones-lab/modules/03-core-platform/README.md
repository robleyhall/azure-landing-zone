# Module 03 — Core Platform Resources

The "shared services" tier Savill calls out at 14:10 as something every
landing zone should have ready before applications land.

## What gets deployed

| Resource | Name | Cost |
|---|---|---|
| Resource Group `rg-{prefix}-platform-{suffix}` | container | $0 |
| Log Analytics Workspace `log-{prefix}-platform-{suffix}` | 30-day retention, PerGB2018 | ~$2/GB ingested (free tier 5 GB/mo) |
| Key Vault `kv-{prefix}-{suffix}` | RBAC-auth, soft-delete 7d | ~$0.03/10k operations |
| Defender for Cloud — VMs | **Free** tier (visibility only) | $0 |

## Deploy

```bash
../../scripts/deploy-module.sh 03-core-platform
```

## Verify

```bash
# Workspace
az monitor log-analytics workspace show \
  --resource-group rg-alzlab-platform-* --workspace-name log-alzlab-* -o table

# Key Vault — confirms RBAC mode
az keyvault show -n kv-alzlab-* --query "properties.enableRbacAuthorization"

# Defender pricing tier (should be Free)
az security pricing show --name VirtualMachines -o table
```

## ⚠️ Soft-delete cost trap

Key Vaults default to **soft-delete on**. After teardown the vault remains
recoverable (and the name is reserved) for `softDeleteRetentionInDays`.
We set 7 days here. Manually purge if you need the name back faster:

```bash
az keyvault purge -n kv-alzlab-<suffix>
```

`CLEANUP.md` covers this.
