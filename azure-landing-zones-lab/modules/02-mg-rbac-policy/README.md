# Module 02 — Management Groups, RBAC, and Policy

Teaches the **scope hierarchy** that Savill draws on his whiteboard
(tenant → MG → subscription → RG → resource), with two separate paths.

## Default path (simulated, single-subscription)

Most users do not have tenant-root elevation. The default `main.bicep`:

- Creates a `governance` resource group
- Authors a **custom RBAC role** ("ALZ Lab Operator") at subscription scope
- Authors a **custom Azure Policy** ("Deny public IP") and assigns it as audit
- Optionally assigns the custom role to a principal you specify

This proves you can build the same governance primitives Savill discusses
without needing tenant access. The trade-off: nothing is *inherited* from
above, so you don't see how MG-scope policy would propagate downward.

```bash
../../scripts/deploy-module.sh 02-mg-rbac-policy
```

## Real-MG path (`./real-mg/`)

If you have **Management Group Contributor at the root MG**, deploy this
variant to create a real two-tier MG hierarchy (`Platform` + `Landing Zones`)
and assign a `Require CostCenter tag` policy at MG scope.

```bash
az deployment mg create \
  --management-group-id <root-mg-id> \
  --location eastus \
  --template-file modules/02-mg-rbac-policy/real-mg/main.bicep \
  --parameters modules/02-mg-rbac-policy/real-mg/main.bicepparam
```

Cleanup order: policy assignments → MGs → role definitions. See `CLEANUP.md`.

## Verify (CLI)

```bash
# Custom role
az role definition list --custom-role-only --query "[?starts_with(roleName,'ALZ Lab Operator')]" -o table

# Custom policy
az policy definition list --query "[?name=='deny-public-ip'].[displayName,policyType]" -o table

# Assignment
az policy assignment show --name audit-public-ip
```

## Cost

$0 — RBAC, Policy, and MGs are all free Azure governance primitives.
