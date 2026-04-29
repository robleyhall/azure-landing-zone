# Module 01 — Subscription Governance

Teaches RG strategy and **how Policy lives above individual resources**. We
deploy two built-in Azure Policy assignments at subscription scope:

| Assignment | Behaviour | Why |
|---|---|---|
| `audit-inherit-costcenter` | Audit-only. Flags resources missing the `CostCenter` tag. | Demonstrates audit vs. enforce. |
| `deny-disallowed-locations` | **Denies** resource creation outside the chosen region + `global`. | The classic "guard rail" Savill calls out. |

We also create a per-app resource group (`rg-{prefix}-app01-{suffix}`) to
demonstrate the *one workload, one RG* lifecycle pattern.

## Deploy

```bash
../../scripts/deploy-module.sh 01-subscription-governance
```

## Verify (CLI)

```bash
# List all subscription-scoped policy assignments
az policy assignment list --query "[?contains(name,'inherit-costcenter') || contains(name,'disallowed-locations')].[name,enforcementMode]" -o table

# Try (and fail) to create something in a denied region — proves the guard rail
az group create -n test-westeurope-fail -l westeurope || echo "Policy denied as expected"
```

## Cost

$0 — Policy assignments and empty RGs are free.
