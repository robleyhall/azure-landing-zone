# Exercises — Module 04: Start-Small Landing Zone

> Prereq: modules 00–04 deployed.

## 🟢 Exercise 4.1 — Inventory the layout

**Objective**: List every RG this module created and explain what each is for.

```bash
az group list --query "[?starts_with(name,'rg-alzlab-')].{name:name, layer:tags.Layer, purpose:tags.Description}" -o table
```

**Success criteria**: You can recite the four-RG ALZ layout from memory:
`identity`, `network`, `management`, `app01`.

---

## 🟢 Exercise 4.2 — Land an app in the right RG

**Objective**: Deploy a small storage account (the cheapest "app" you can
deploy) into the **app01** RG and confirm the inheritance + audit policies
catch it correctly.

```bash
app_rg=$(az group list --query "[?contains(name,'-app01-') && starts_with(name,'rg-alzlab-')].name | [0]" -o tsv)

# This will SUCCEED — secure transfer is on by default in current API
az storage account create \
  --name "stalzlab$RANDOM" \
  --resource-group "$app_rg" \
  --location eastus \
  --sku Standard_LRS \
  --https-only true \
  --allow-blob-public-access false
```

**Success criteria**: Storage account creates. Wait ~5 min, then check the
compliance state of the `audit-secure-storage` and `audit-no-public-blob`
assignments — your new account should be **Compliant**.

---

## 🟡 Exercise 4.3 — Break one of the audit policies on purpose

**Objective**: Create a storage account that **violates** the
`audit-no-public-blob` policy, and watch it show up as non-compliant.

```bash
az storage account create \
  --name "stalzlabbad$RANDOM" \
  --resource-group "$app_rg" \
  --location eastus \
  --sku Standard_LRS \
  --allow-blob-public-access true   # 🚩 the violation
```

Wait ~10 min, then:
```bash
az policy state list \
  --filter "PolicyAssignmentName eq 'audit-no-public-blob'" \
  --query "[].[resourceId,complianceState]" -o table | head
```

**Success criteria**: The bad account appears with `complianceState=NonCompliant`.
Audit didn't *block* the deployment but it surfaced the issue.

---

## 🔴 Exercise 4.4 — Convert audit-only to a real initiative

**Objective**: Combine the three audit assignments from this module into a
single **policy initiative** (a.k.a. policy set) named
`alz-lab-starter-baseline`. Assign the initiative once instead of three
individual policies.

Hints:
- `Microsoft.Authorization/policySetDefinitions` is the resource type.
- `policyDefinitions` is an array of `{ policyDefinitionId }` references.
- After defining, replace the three `policyAssignments` resources with one
  `policyAssignments` referencing the initiative ID.

**Why this matters**: This is exactly how the real ALZ Bicep accelerator
ships the *Connectivity*, *Identity*, *Corp*, and *Online* policy bundles
— each is one initiative, not 50 individual assignments.

**Success criteria**: One assignment in `az policy assignment list` instead of
three; compliance state is identical to before the consolidation.

---

## 🔴 Exercise 4.5 — Operational scenario: "Why did my deploy fail?"

**Scenario**: A teammate gets `RequestDisallowedByPolicy` deploying to the
`network` RG. They blame your starter policies but you suspect it's the
`deny-disallowed-locations` policy from module 01.

**Task**: Without asking them, determine which policy actually blocked the
deployment.

```bash
# Activity log filter — most reliable trace
az monitor activity-log list \
  --resource-group rg-alzlab-network-<suffix> \
  --status Failed \
  --query "[?contains(operationName.value,'write')].{when:eventTimestamp,by:caller,what:operationName.localizedValue,why:properties.statusMessage}" \
  -o table | head
```

**Success criteria**: You can read the `policyDefinitionId` from the failure
record and identify the assignment, the definition, and (if applicable) the
parameter that caused the deny.
