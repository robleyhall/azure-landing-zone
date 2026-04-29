# Exercises — Module 03: Core Platform Resources

> Prereq: module 03 deployed.

## 🟢 Exercise 3.1 — Read your first KQL

**Objective**: Run a Kusto query against the lab's Log Analytics workspace.

```bash
ws_id=$(az monitor log-analytics workspace list \
  --query "[?starts_with(name,'log-alzlab-')].customerId | [0]" -o tsv)

az monitor log-analytics query \
  --workspace "$ws_id" \
  --analytics-query "AzureActivity | where TimeGenerated > ago(1h) | summarize count() by OperationNameValue | top 10 by count_" \
  -o table
```

**Success criteria**: You see a table of recent operations and can identify
deployments your earlier modules made.

> If the result is empty, the workspace may not have ingested data yet.
> Workspace data ingestion can take 5–15 minutes the first time.

---

## 🟢 Exercise 3.2 — Grant yourself Key Vault Secrets Officer

**Objective**: With RBAC-auth Key Vault, you can't read/write secrets without
an RBAC role even if you're the subscription Owner. Fix that.

```bash
my_oid=$(az ad signed-in-user show --query id -o tsv)
kv_name=$(az keyvault list --query "[?starts_with(name,'kv-alzlab-')].name | [0]" -o tsv)
kv_scope=$(az keyvault show -n "$kv_name" --query id -o tsv)

az role assignment create \
  --assignee "$my_oid" \
  --role "Key Vault Secrets Officer" \
  --scope "$kv_scope"

# Now this works:
az keyvault secret set --vault-name "$kv_name" --name demo-secret --value "hello"
az keyvault secret show --vault-name "$kv_name" --name demo-secret --query value -o tsv
```

**Success criteria**: You set and read a secret. Without the role, you get a
403 with `Caller is not authorized to perform action on resource`.

**Why this matters**: Key Vault has TWO permission models — the legacy
*access-policy* model and the modern *RBAC* model. We use RBAC because it
inherits from the subscription, supports JIT/PIM, and is auditable through
Azure Activity. The migration from access policies has been Microsoft's
recommended path since 2022.

---

## 🟡 Exercise 3.3 — Discover Defender's free recommendations

**Objective**: Find what Defender for Cloud is checking for free.

In the Portal: **Microsoft Defender for Cloud → Recommendations**, filter to
your lab subscription. Read at least 5 recommendations and their severity.

CLI alternative:
```bash
az security assessment list --query "[?contains(displayName,'') ] | [0:10].[displayName,status.code,status.severity]" -o table
```

**Success criteria**: You can name three recommendations Defender's *free*
tier surfaces and what would change in the *paid* (Defender for Servers Plan 2)
tier — typically: vulnerability assessment, file integrity monitoring, JIT VM
access.

---

## 🔴 Exercise 3.4 — Operational scenario: the soft-delete trap

**Scenario**: A teammate destroyed their lab Key Vault yesterday. Today they
try to redeploy with the same `prefix` and get `VaultAlreadyExists`. Why? Fix it.

**Task**:
1. Identify the soft-deleted vault that's holding the name:
   ```bash
   az keyvault list-deleted --query "[?starts_with(name,'kv-alzlab-')]" -o table
   ```
2. Decide whether to recover or purge. (For this lab — purge.)
3. Purge it:
   ```bash
   az keyvault purge -n kv-alzlab-<suffix>
   ```
4. Redeploy module 03 — confirm name resolves.

**Success criteria**: Redeploy succeeds. You can articulate that
`enableSoftDelete: true` (which is now non-disable-able by Microsoft as of
Feb 2025) means vault names remain reserved for `softDeleteRetentionInDays`
after deletion.

---

## 🔴 Exercise 3.5 — Wire diagnostic settings to the workspace

**Objective**: Send Key Vault audit logs to the Log Analytics workspace
created here.

Hints:
- `Microsoft.Insights/diagnosticSettings` resource at the Key Vault scope
- Categories: `AuditEvent`, `AzurePolicyEvaluationDetails`
- Add it to `modules/03-core-platform/platform.bicep`, redeploy, set a secret,
  then query `AzureDiagnostics | where ResourceType == "VAULTS"` after ~10 min.

**Success criteria**: Your KQL returns audit events for the secret operations
you ran in 3.2.
