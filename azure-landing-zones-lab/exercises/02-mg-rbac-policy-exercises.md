# Exercises — Module 02: Management Groups, RBAC, and Policy

> Prereq: module 02 deployed (default variant or `real-mg/`).

## 🟢 Exercise 2.1 — Inspect the custom role

**Objective**: Find and read the `ALZ Lab Operator` custom role definition.

```bash
az role definition list --custom-role-only --query "[?starts_with(roleName,'ALZ Lab Operator')]" -o yaml
```

**Success criteria**: You can name (a) the four allowed actions, (b) the
assignable scope, (c) why `*/read` is broad but safe.

---

## 🟢 Exercise 2.2 — Assign the custom role to yourself

**Objective**: Get an object ID, redeploy with `labOperatorPrincipalId` set,
and confirm the role assignment appears.

```bash
my_oid=$(az ad signed-in-user show --query id -o tsv)
echo "$my_oid"

# Redeploy module 02 with the parameter overridden
az deployment sub create \
  --location eastus \
  --template-file modules/02-mg-rbac-policy/main.bicep \
  --parameters modules/02-mg-rbac-policy/main.bicepparam \
  --parameters labOperatorPrincipalId="$my_oid"

# Verify
az role assignment list --assignee "$my_oid" --query "[?contains(roleDefinitionName,'ALZ Lab Operator')]" -o table
```

**Success criteria**: One assignment, scoped to your subscription.

---

## 🟡 Exercise 2.3 — Find the policy effect

**Objective**: Without re-reading `main.bicep`, determine what *effect* the
`deny-public-ip` policy currently uses.

Hint: `az policy definition show --name deny-public-ip --query "policyRule"` returns the rule.

**Success criteria**: You correctly identify it's `audit` (not `deny`) and
can articulate the difference.

---

## 🔴 Exercise 2.4 — Promote audit → deny safely

**Objective**: Change the policy from `audit` to `deny`, redeploy, then prove
it blocks a public IP creation **without** breaking any existing public IPs in
the subscription.

Steps:
1. Run `az network public-ip list --query "[].{name:name, rg:resourceGroup}" -o table` first — note any pre-existing IPs.
2. Edit `modules/02-mg-rbac-policy/main.bicep`, change `effect: 'audit'` → `effect: 'deny'`.
3. Redeploy.
4. Try to create a new public IP — confirm it's denied.
5. Confirm pre-existing public IPs still work (deny doesn't retroactively delete).

**Success criteria**:
- New public IP creation fails with `RequestDisallowedByPolicy`
- Pre-existing public IPs are untouched and operational

**Why this matters**: This is the canonical "tighten a guard rail" move and
the failure mode you must understand: `deny` blocks *future* writes but is
not retroactive. Existing non-compliant resources show up in the compliance
report as `NonCompliant` but keep running. To remediate them you need a
separate `Modify` policy or a manual cleanup.

---

## 🔴 Exercise 2.5 — Operational scenario: the breakglass exception

**Scenario**: A SecOps engineer needs to investigate a live incident and
genuinely needs a public IP attached to a forensic VM for 4 hours.

**Task**: Document the workflow. Write Bicep (or `az policy exemption create`
commands) for a **time-boxed** exemption that auto-expires.

```bash
# Sketch:
az policy exemption create \
  --name forensic-incident-2025-04-29 \
  --policy-assignment $(az policy assignment show -n audit-public-ip --query id -o tsv) \
  --exemption-category Waiver \
  --display-name "SecOps incident — public IP for forensic VM" \
  --description "Approved by CISO. Ticket SEC-1234." \
  --expires-on 2025-04-29T20:00:00Z \
  --resource-group rg-alzlab-governance-<suffix>
```

**Success criteria**: Exemption is visible in `az policy exemption list` and
has an `expiresOn` in the future. After expiration, public IP creation in
that RG is blocked again.

---

## 🟡 Exercise 2.6 (real-MG variant only)

**Objective**: Confirm policy inheritance from MG → subscription.

After deploying `02-mg-rbac-policy/real-mg/main.bicep`:

1. Move your lab subscription under the `ALZ Lab — Landing Zones` MG (Portal: *Management Groups* → *Move*)
2. Try to create an RG **without** a `CostCenter` tag.
3. Observe the `Require: CostCenter tag on RGs` policy block it — even though the policy is assigned at MG, not your subscription.

**Success criteria**: The deny error message includes `policyAssignment` ID
that resolves to the MG-scope assignment, not a subscription-scope one.

> ⚠️ Move the subscription back when done. MGs you've created can't be
> deleted while subscriptions live underneath them.
