# Azure Landing Zones — Hands-On Lab Guide

## Based on: *Azure Landing Zones Overview* (John Savill's Technical Training)

> Source video: <https://www.youtube.com/watch?v=mluS8ovuBKg> · 44:56 · 2021-05-04

This guide walks you, end-to-end, through building a working Azure Landing
Zone with modern Bicep tooling. The video is from 2021 and demos Azure
Blueprints, which Microsoft is **retiring on July 11, 2026**. The *concepts*
in the video are timeless; the *tooling* this guide uses (Bicep + the ALZ
accelerator approach) is the current path.

## About this lab

You will deploy, in six modules:

1. **Foundation bootstrap** — the lab's naming convention and shared metadata.
2. **Subscription governance** — RG strategy and Policy as a guard rail.
3. **MG / RBAC / Policy** — the scope hierarchy, with a real-MG variant for users with elevation.
4. **Core platform resources** — the shared Log Analytics workspace, Key Vault, and Defender baseline.
5. **Start-Small Landing Zone** — the canonical 4-RG ALZ-lite layout plus a starter audit policy bundle.
6. **Enterprise-Scale (subset)** — a hub-spoke topology with peered VNets and optional Firewall/VPN gateway.

By the end you'll have a working multi-resource environment that mirrors
the architectural intent of the official ALZ accelerator, with the cost
turned down so you can leave it running for study.

## How to use this guide

- Work through modules **sequentially**. Later modules reference earlier outputs.
- For each module: read **Concepts**, run **Deploy**, then complete **Explore & Verify**, then **Exercises**.
- Don't skip the exercises. Deployment is muscle memory; the exercises are where the actual learning happens.
- After every session, run `./scripts/estimate-cost.sh` to confirm you're not accidentally burning money.

## Prerequisites

- Azure subscription (Pay-as-you-go, MSDN/VS, EA, Student, or paid). Free trial works for modules 1–4 but not module 5's optional Firewall.
- `az` CLI ≥ 2.60 with `az bicep` installed
- `jq`, `bash`, `curl`
- **Owner or Contributor** at subscription scope for the default modules
- *Optional, only for the `real-mg/` variant of module 02:* Management Group Contributor at root MG; tenant-root elevation for the initial role assignment

Validate your environment:
```bash
./prerequisites/check-prerequisites.sh
```

## Lab map

| # | Module | What you'll build | Deploy time | Cost (idle) |
|---|---|---|---|---|
| 00 | Foundation | 1 resource group, naming/tag outputs | 30 s | $0 |
| 01 | Subscription governance | RG + 2 policy assignments | 1 min | $0 |
| 02 | MG / RBAC / Policy | Custom role + custom policy + governance RG | 1 min | $0 |
| 03 | Core platform | LAW + Key Vault + Defender free | 3 min | ~$0 idle |
| 04 | Start-Small ALZ | 4 RGs + 3 audit policies | 1 min | $0 |
| 05 | Enterprise-Scale (default) | 2 VNets + bidirectional peering | 2 min | $0 (peering free) |
| 05 | (with Firewall on) | + Azure Firewall + public IP | +10 min | **~$30/day** |

---

# Module 00 — Foundation

## Learning Objectives

After completing this module, you will be able to:
- Deploy a Bicep file at **subscription scope**
- Establish a naming convention that disambiguates your lab from other tenants' labs
- Apply consistent tags via Bicep `var` rather than copy-pasting per resource

## Why This Matters

Naming and tagging are the things you *cannot* retrofit cheaply. Every later
module pulls `prefix`, `suffix`, and `commonTags` from this module's outputs
(via parameter copy-paste in this lab; in production you'd use a deployment
stack or Terraform module composition).

## Concepts Overview

- **Resource group**: a lifecycle and governance unit, *not* a security boundary.
  Resources in different RGs can still talk to each other freely. (Savill, 02:49)
- **Tags**: metadata key/value pairs. Have to be enforced — Azure won't add
  them for you (until you assign a Modify policy, see exercise 1.3).
- **Naming convention**: this lab uses `{type}-{prefix}-{purpose}-{suffix}`.
  `prefix` keeps your stuff distinguishable; `suffix` is a short hash that
  guarantees globally-unique names (Storage, Key Vault) don't collide.

## Deploy

```bash
./scripts/deploy-module.sh 00-foundation
```

Deploys: 1 resource group, ~30s.

You can override the prefix:
```bash
az deployment sub create \
  --location eastus \
  --template-file modules/00-foundation/main.bicep \
  --parameters prefix=myalz
```

## Explore & Verify

```bash
./scripts/validate/validate-00.sh
```

In the **Portal**: *Resource groups* → filter for `alzlab`. Open the RG and
inspect the *Tags* blade — you should see `Lab=azure-landing-zones`,
`Module=00-foundation`, `Purpose`, `CostCenter=LabStudy`.

## Exercises

There aren't any for module 00 — it exists to seed naming. Move on to module 01.

## Key Takeaways

- `targetScope = 'subscription'` is required when your Bicep creates RGs.
- Tags are inherited only via Policy, never by default. Plan accordingly.
- A sensible suffix function (`uniqueString(subscription().id, prefix)`) is
  deterministic across redeploys, which keeps Bicep idempotent.

## Source Reference

- **Video**: 02:49–06:30 (Core Azure concepts)
- **Doc**: [CAF — Resource organization](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/resource-organization)

---

# Module 01 — Subscription Governance

## Learning Objectives

After completing this module, you will be able to:
- Assign built-in Azure policies at subscription scope
- Differentiate `audit` from `deny` enforcement
- Read the compliance state of an assignment via CLI and Portal
- Recognize when a policy denies a request and parse the error

## Why This Matters

This is what Savill drills repeatedly: in the cloud you don't have an
ops gatekeeper enforcing standards. **Policy is your gatekeeper.** Without
deny-effect policies, anyone with Contributor in your sub can deploy a Tier-0
storage account in West India with anonymous public access, and you'll
discover it on the bill.

## Concepts Overview

- **Policy assignment scope** matters: subscription-scope assignments apply
  to every RG and resource within. (Savill, 09:31)
- **`audit` effect**: emits a non-compliance record but allows the operation. Used to *learn before locking down*.
- **`deny` effect**: blocks the API call. Returns `RequestDisallowedByPolicy` to the caller.
- **Built-in vs. custom**: the two policies here are both built-ins (Microsoft authors them). You'll author your first custom policy in module 02.
- **Enforcement mode** `Default` vs. `DoNotEnforce`: the latter keeps the assignment for compliance reporting but disables the deny side-effect. Useful for breakglass.

## Deploy

```bash
./scripts/deploy-module.sh 01-subscription-governance
```

Watch the deployment output. The two policy assignments are created in
~30 seconds; the RG follows immediately.

## Explore & Verify

```bash
./scripts/validate/validate-01.sh
```

Then prove the deny works:
```bash
# Should fail
az group create -n alzlab-deny-test -l westeurope
```

You should see something like:
```
Policy 'deny-disallowed-locations' has effect Deny.
```

In the **Portal**: *Policy → Compliance* → filter to your subscription.
Open `Audit: Inherit CostCenter tag from RG`. Note the breakdown of compliant
vs. non-compliant resources.

## Exercises

See [`exercises/01-subscription-governance-exercises.md`](./exercises/01-subscription-governance-exercises.md):
4.1 (confirm deny), 4.2 (audit compliance), 4.3 (promote to enforce), 4.4 (region exception).

## Key Takeaways

- `audit` + `enforcementMode: Default` ≠ blocking. Audit assignments inform; they don't gate.
- A `deny` policy doesn't retroactively delete non-compliant resources; it only blocks future writes.
- Use **policy exemptions** (not policy parameter changes) for one-off deviations.
- Subscription-scope assignments inherit down to RGs and resources automatically.

## Source Reference

- **Video**: 09:31–11:44 (RBAC and policy)
- **Doc**: [Azure Policy overview](https://learn.microsoft.com/en-us/azure/governance/policy/overview)

---

# Module 02 — Management Groups, RBAC, and Policy

## Learning Objectives

After completing this module, you will be able to:
- Author a custom Azure RBAC role definition with a least-privilege action list
- Author a custom Azure Policy definition (the JSON `policyRule` structure)
- Distinguish a policy *definition* from a policy *assignment*
- *(Real-MG variant only)* Deploy a Bicep file at management-group scope and observe inheritance

## Why This Matters

The built-in roles (Owner, Contributor, Reader) are sledgehammers. Real
landing zones need surgical roles for things like "stop-and-start VMs but
don't change anything else". Likewise, the policy built-ins cover ~80% of
needs but the last 20% — your org's specific guard rails — needs custom
authoring. Custom roles + custom policies are the primitives Savill flags
at 09:31, generalized.

## Concepts Overview

- **Role definition** vs **assignment**: definition is the *capability*
  (allowed actions); assignment is *who* gets it *where*. Savill's whiteboard
  at 09:31 shows them as separate constructs for a reason.
- **`assignableScopes`** on a role definition limits where it can be assigned.
  We use the subscription ID — narrow enough that lab roles don't pollute
  other subs.
- **Policy definition `policyRule`** has two sides: `if` (a condition) and
  `then` (an effect). Effects: `audit`, `deny`, `modify`, `deployIfNotExists`,
  `disabled`.
- **Inheritance**: in the real-MG variant, a policy assigned to MG `Platform`
  cascades to every subscription and every RG and every resource under it.
  Savill demos this at 07:45–11:44 by drawing nested boxes; the lab proves it
  empirically in exercise 2.6.

## Deploy

Default (single-subscription, simulated):
```bash
./scripts/deploy-module.sh 02-mg-rbac-policy
```

Real-MG variant (only if you have root-MG Contributor):
```bash
az deployment mg create \
  --management-group-id <root-mg-id> \
  --location eastus \
  --template-file modules/02-mg-rbac-policy/real-mg/main.bicep \
  --parameters modules/02-mg-rbac-policy/real-mg/main.bicepparam
```

## Explore & Verify

```bash
./scripts/validate/validate-02.sh
```

In the **Portal**: *Subscriptions → (your sub) → Access control (IAM) →
Roles tab → search "ALZ Lab Operator"*. Click into it; review *Permissions*
to confirm the `*/read` + VM start/stop actions.

For the policy: *Policy → Definitions → filter to Custom → deny-public-ip*.
View the JSON; identify the `if/then` block.

## Exercises

See [`exercises/02-mg-rbac-policy-exercises.md`](./exercises/02-mg-rbac-policy-exercises.md):
2.1 (read the role), 2.2 (assign it to yourself), 2.3 (find the effect), 2.4 (audit→deny), 2.5 (breakglass exemption), 2.6 (real-MG inheritance).

## Key Takeaways

- Custom roles are durable. Define once, assign anywhere within `assignableScopes`.
- Custom policies live in the management plane; they're free.
- Always start a new policy as `audit`. Run a compliance scan. *Then* promote to `deny`.
- MG-scope policies are the canonical landing-zone enforcement point — they apply uniformly to every workload subscription beneath.

## Source Reference

- **Video**: 06:30–11:44 (Identity, Management Groups, RBAC and policy)
- **Doc**: [Azure RBAC custom roles](https://learn.microsoft.com/en-us/azure/role-based-access-control/custom-roles)

---

# Module 03 — Core Platform Resources

## Learning Objectives

After completing this module, you will be able to:
- Deploy a Log Analytics workspace and run KQL against it
- Deploy a Key Vault in **RBAC-auth** mode (vs. legacy access policies)
- Verify Defender for Cloud's free tier coverage
- Recognize the soft-delete cost trap when a Key Vault is destroyed

## Why This Matters

These three resources show up at 14:10 of the video as the "you'll always
want these" platform-level services. Log Analytics is the destination for
nearly every diagnostic setting in Azure. Key Vault is where you store
the secrets your applications need. Defender for Cloud is the security
posture-management plane. All three are ALZ-mandatory.

## Concepts Overview

- **Log Analytics workspace**: a Kusto database. Resources stream telemetry
  into it via *diagnostic settings*. KQL is the query language.
- **PerGB2018 SKU**: the modern pay-per-GB pricing tier. First 5 GB/month are free.
- **Key Vault RBAC-auth mode** (`enableRbacAuthorization: true`): the
  modern permission model. Replaces the legacy `accessPolicies` array with
  Azure RBAC scoped to vault, secret, key, or certificate.
- **Soft-delete**: deleting a vault doesn't release the name immediately.
  Microsoft made soft-delete non-disable-able in Feb 2025.
- **Defender for Cloud Free tier**: gives you Foundational CSPM
  (recommendations, secure score). Plan 2 (paid) adds threat detection,
  vulnerability assessment, JIT, FIM. We use Free.

## Deploy

```bash
./scripts/deploy-module.sh 03-core-platform
```

Deploys: 1 RG, 1 workspace, 1 Key Vault, 1 Defender pricing setting. ~3 min.

## Explore & Verify

```bash
./scripts/validate/validate-03.sh
```

Run your first KQL:
```bash
ws_id=$(az monitor log-analytics workspace list \
  --query "[?starts_with(name,'log-alzlab-')].customerId | [0]" -o tsv)
az monitor log-analytics query --workspace "$ws_id" \
  --analytics-query "AzureActivity | take 10" -o table
```

In the **Portal**: *Defender for Cloud → Recommendations*. Even with the
free tier, you should see a list of posture recommendations.

## Exercises

See [`exercises/03-core-platform-exercises.md`](./exercises/03-core-platform-exercises.md):
3.1 (KQL), 3.2 (KV RBAC), 3.3 (Defender recommendations), 3.4 (soft-delete trap), 3.5 (diagnostic settings).

## Key Takeaways

- Always RBAC-auth Key Vaults. Access policies are deprecated.
- Soft-delete is on by default and you cannot turn it off. Plan teardown around the retention window.
- Log Analytics ingestion can lag 5–15 minutes the first time. Don't panic.
- Defender for Cloud Free tier gives you a lot — turn it on for every subscription.

## Source Reference

- **Video**: 14:10–16:17 (Key types of resource)
- **Docs**:
  - [Log Analytics workspace overview](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/log-analytics-workspace-overview)
  - [Key Vault RBAC](https://learn.microsoft.com/en-us/azure/key-vault/general/rbac-guide)
  - [Defender for Cloud pricing](https://learn.microsoft.com/en-us/azure/defender-for-cloud/concept-defender-for-cloud-overview)

---

# Module 04 — Start-Small Landing Zone (modern)

## Learning Objectives

After completing this module, you will be able to:
- Stamp out the canonical ALZ-lite RG layout
- Deploy a bundle of related audit-only policies
- Articulate what the *retired* CAF Foundation Blueprint used to do
- Recognize when to graduate from this scaled-down pattern to enterprise-scale

## Why This Matters

This is the substantive replacement for what Savill demos at 22:00–28:30.
The CAF Foundation Blueprint and CAF Migration Blueprint products are
[retiring 2026-07-11](https://learn.microsoft.com/en-us/azure/governance/blueprints/overview).
Their architectural intent — a sane starting set of RGs and policies — has
not gone away; it has migrated into the [ALZ Bicep accelerator](https://github.com/Azure/ALZ-Bicep)
and the ALZ PowerShell module. This module reproduces that intent in a
form simple enough to read end-to-end.

## Concepts Overview

- **The 4-RG layout** (identity / network / management / app) is the canonical
  separation of concerns. Identity workloads live where domain controllers
  go; network is where shared VNets, NSGs, and (in module 05) the hub VNet
  go; management holds your monitoring and automation accounts; each app
  gets its own RG, never sharing with another app's lifecycle.
- **Policy initiative** (a.k.a. policy set): a named bundle of policy
  definitions assigned together. The real ALZ accelerator ships a giant
  initiative for each landing-zone archetype (Connectivity, Identity, Corp,
  Online). Exercise 4.4 has you build a small one.
- **DeployIfNotExists vs Audit**: Network Watcher is canonically deployed by
  a DINE policy, but DINE needs a managed identity and a remediation pass.
  This lab uses the assignment in `DoNotEnforce` mode to keep things safe.

## Deploy

```bash
./scripts/deploy-module.sh 04-start-small-alz
```

## Explore & Verify

```bash
./scripts/validate/validate-04.sh
```

Confirm the 4 RGs exist and inherit the `Layer` tag from their definition.

In the **Portal**: *Policy → Compliance*. Find the three new audit
assignments. Each will gradually populate as Azure scans your sub
(initial scan is asynchronous; allow ~10 min).

## Exercises

See [`exercises/04-start-small-alz-exercises.md`](./exercises/04-start-small-alz-exercises.md):
4.1 (inventory), 4.2 (compliant deploy), 4.3 (intentional violation), 4.4 (consolidate to initiative), 4.5 (operational scenario).

## 📖 Deep dive: What replaces Blueprints?

| Blueprint feature | Modern replacement |
|---|---|
| Deploy a curated set of resources | Bicep / Terraform IaC + deployment stacks |
| Lock down deployed resources | `Microsoft.Authorization/locks` resource |
| Track which version deployed where | Source control + deployment stack metadata |
| Stamp into many subscriptions | ALZ accelerator (Bicep / Terraform / PS module) |

The conceptual win of Blueprints (a versioned, lockable bundle) hasn't
migrated cleanly to a single replacement. **Deployment stacks** are the
closest thing for the lock-and-track use case.

## Key Takeaways

- One RG per workload lifecycle. Never share workloads across RGs.
- An initiative beats N individual assignments for any nontrivial set.
- Audit before enforce. Always.
- Blueprints are dead-tooling — focus on what they were trying to achieve, not the tool itself.

## Source Reference

- **Video**: 18:25–28:30 (Landing zone introduction, starting small, deploying small-scale, migration)
- **Docs**:
  - [Azure Landing Zones — design areas](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-areas)
  - [ALZ Bicep accelerator](https://github.com/Azure/ALZ-Bicep)
  - [Azure Blueprints retirement notice](https://learn.microsoft.com/en-us/azure/governance/blueprints/overview)

---

# Module 05 — Enterprise-Scale (hub-spoke subset)

## Learning Objectives

After completing this module, you will be able to:
- Compose a hub-spoke topology from VNets and peerings in Bicep
- Reason about CIDR planning and subnet sizing (especially `AzureFirewallSubnet`)
- Toggle costly resources behind feature flags without rewriting the Bicep
- Articulate the trade-offs between hub-spoke and Virtual WAN

## Why This Matters

Hub-spoke is the dominant network topology for enterprise Azure. Even
greenfield orgs land here within 2–3 years of starting. Module 05 gives
you the **smallest possible working version** so you can read every piece
end-to-end. The real ALZ accelerator's hub is identical in shape; it just
adds Firewall, Bastion, Private DNS Zones, and Azure Monitor Private Link
Scope by default.

## Concepts Overview

- **Hub VNet**: contains shared connectivity services (Firewall, VPN/ER
  gateway, DNS resolver). One per region typically.
- **Spoke VNet**: per-application or per-environment. Peers to the hub for
  shared services and outbound; does **not** peer to other spokes (peering
  is non-transitive).
- **Subnet name conventions**: `AzureFirewallSubnet` and `GatewaySubnet`
  are *required* names for those resources. Azure rejects deployments
  that try to use generic names. Minimum sizes: `/26` for AzureFirewallSubnet,
  `/27` recommended for GatewaySubnet.
- **`allowGatewayTransit` + `useRemoteGateways`**: paired flags that let
  spokes route through the hub's VPN/ER gateway. We toggle these only when
  the gateway is deployed.
- **Peering pricing**: free within a region; charged per GB across regions
  *and* on egress. The lab keeps everything in `eastus` so peering is free.
- **Why optional Firewall/Gateway are off**: a Standard Azure Firewall is
  ~$30/day. A VpnGw1 is ~$4.50/day. These are study-killers if forgotten.

## Deploy

```bash
./scripts/deploy-module.sh 05-enterprise-scale-alz
```

To exercise the firewall, edit `modules/05-enterprise-scale-alz/main.bicepparam`:
```bicep
param deployFirewall = true
```
Redeploy. Complete your exercise. Then **flip it back to `false` and redeploy**
to remove the firewall and stop billing.

## Explore & Verify

```bash
./scripts/validate/validate-05.sh
```

Examine peering state — both directions must be `Connected`. Inspect the
hub's subnets — confirm `AzureFirewallSubnet` is /26 and `GatewaySubnet` is /27.

In the **Portal**: *Virtual networks → vnet-alzlab-hub-* → Peerings*. You'll
see exactly one outbound peering (to the spoke) with state Connected. Click
into it to see the gateway transit settings.

## Exercises

See [`exercises/05-enterprise-scale-alz-exercises.md`](./exercises/05-enterprise-scale-alz-exercises.md):
5.1 (peering state), 5.2 (plan a 3rd spoke), 5.3 (NSG on the spoke), 5.4 (turn FW on→route→off), 5.5 (VWan comparison).

## Key Takeaways

- Peering is **non-transitive**. Spoke ↔ Spoke needs Firewall/NVA + UDRs.
- `AzureFirewallSubnet` and `GatewaySubnet` are reserved subnet names.
- Use parameter flags + redeploy to "pause" expensive optional resources.
- Hub-spoke gives you control; Virtual WAN gives you transitive routing for free at higher base cost.

## Source Reference

- **Video**: 30:14–42:33 (Enterprise-ready landing zones, architecture, deployment)
- **Docs**:
  - [Hub-spoke topology](https://learn.microsoft.com/en-us/azure/architecture/networking/architecture/hub-spoke)
  - [VWan vs hub-spoke](https://learn.microsoft.com/en-us/azure/architecture/networking/architecture/networking-virtual-wan)
  - [ALZ accelerator GitHub](https://github.com/Azure/ALZ-Bicep)

---

# Comprehensive Review

## What You've Built

A complete, working Azure Landing Zone:

| Layer | Resources |
|---|---|
| Governance | 4 policy assignments at subscription scope, 1 custom policy definition, 1 custom RBAC role |
| Platform | Log Analytics workspace, Key Vault (RBAC), Defender for Cloud (free) |
| Foundation | 4 ALZ-lite RGs (identity, network, management, app01) |
| Connectivity | Hub-spoke topology with bidirectional VNet peering |
| Optional | Azure Firewall, VPN Gateway (off by default) |

Total resource count, defaults: **~12 deployed resources + 6 governance objects**, costing **~$0/day** at idle.

## What You've Learned

**Governance & Policy**
- Built-in vs. custom policy authorship
- The five common effects (`audit`, `deny`, `modify`, `deployIfNotExists`, `disabled`)
- The audit-then-promote workflow
- Scope inheritance: tenant → MG → subscription → RG → resource
- Policy exemptions for breakglass scenarios

**Identity & Access**
- Custom RBAC role authoring with `assignableScopes`
- The role-definition vs. role-assignment split
- Why Key Vault RBAC-auth replaces legacy access policies

**Platform**
- Log Analytics workspaces + Kusto query basics
- Key Vault soft-delete and the name-reservation trap
- Defender for Cloud free tier capabilities

**Architecture**
- The canonical 4-RG ALZ-lite layout
- Hub-spoke composition and the non-transitive peering gotcha
- Reserved subnet names (`AzureFirewallSubnet`, `GatewaySubnet`) and their sizing constraints
- Hub-spoke vs. Virtual WAN trade-offs

**Tooling**
- Multi-scope Bicep (`subscription`, `resourceGroup`, `managementGroup`)
- `az deployment sub create` and `az deployment mg create`
- Audit-only deploy patterns to keep labs non-destructive
- The `param`-gated optional-resource pattern for cost control

## Concept Mastery Checklist

For each item, ask: *can I explain it? Can I configure it? Can I troubleshoot it?*

- [ ] I can write a `targetScope = 'subscription'` Bicep file from scratch
- [ ] I can identify whether an effect is `audit` or `deny` from a `policyRule` JSON
- [ ] I can author a custom RBAC role with `actions` / `notActions` / `assignableScopes`
- [ ] I can read `RequestDisallowedByPolicy` errors and trace them back to the assignment
- [ ] I can choose between policy parameter-change vs. policy exemption for an exception
- [ ] I can explain why peering is non-transitive and how Firewall+UDRs fix it
- [ ] I can size `AzureFirewallSubnet` and `GatewaySubnet` correctly
- [ ] I can describe the difference between Key Vault access-policy mode and RBAC-auth mode
- [ ] I can trace a Key Vault soft-delete and recover or purge a vault by name
- [ ] I can describe what the retired CAF Foundation Blueprint used to do, and what replaces it today
- [ ] I can explain when to use Virtual WAN instead of hub-spoke

## Real-World Scenarios

1. **"We need to comply with a data-residency mandate that limits us to two regions."**
   *Approach:* `Allowed locations` policy at MG scope, parametrized to those two regions, deny effect. Add an exemption process for one-off audits with a CISO sign-off field in the description.

2. **"Our security team wants every storage account to disable public blob access by default, but we have legacy CDN-fronted accounts that need it."**
   *Approach:* `audit-no-public-blob` at MG scope (where it inherits broadly), exemptions on the legacy accounts, paired with a Defender for Storage alert for any *new* anonymous access attempts.

3. **"A new business unit is onboarding. They need their own subscription, the same governance baseline, and isolated networking."**
   *Approach:* Move the new sub under the `Landing Zones` MG (gets all inherited policies for free). Deploy a copy of module 05 with a non-overlapping CIDR. Add the BU's NSG/RBAC requirements as an additional initiative on their RGs.

4. **"We need to investigate a compromised VM. Forensics needs SSH from a specific external IP for 4 hours."**
   *Approach:* A time-boxed policy exemption (see exercise 2.5) plus a JIT VM access request through Defender for Cloud. Audit log the entire workflow.

5. **"The Bicep fights us when we try to deploy at MG scope — getting `AuthorizationFailed`."**
   *Approach:* MG-scope deployments need MG Contributor at the *target* MG and Reader on every parent. The error usually means the user has Owner on a sub but no MG-level role. Check `az role assignment list --scope /providers/Microsoft.Management/managementGroups/<id>`.

6. **"Our cost is ballooning. The VPN Gateway and Firewall costs spike at month-end."**
   *Approach:* Set Cost Management alerts (see `COST-ESTIMATE.md`). Review whether the Firewall is genuinely needed 24/7. If only ~10% utilization, evaluate Azure Firewall Manager + secure hubs (VWan) for shared-Firewall cost amortization across spokes.

7. **"A Bicep redeploy of module 03 fails with `VaultAlreadyExists` even though we deleted the RG yesterday."**
   *Approach:* Soft-delete trap. `az keyvault list-deleted` to find it, then `az keyvault purge` to release the name. Document this in your team's runbook so others don't hit the same wall.

8. **"Audit reports a non-compliance for `Network Watcher should be present` but our network team insists they don't need it."**
   *Approach:* Network Watcher is auto-deployed in most regions on the first NSG flow log creation, but only if the resource provider is registered. Check `az provider show -n Microsoft.Network --query registrationState`. If not registered, the audit will report non-compliant; the fix is registration, not exemption.

## Certification Overlap (Light-Touch)

This lab is **not exam prep**, but the operational skills you've practiced
overlap meaningfully with several Microsoft Azure certifications:

- **AZ-305 — Designing Microsoft Azure Infrastructure Solutions**: governance design (modules 01–04), networking (module 05), landing-zone strategy (modules 04–05).
  [Study guide](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/az-305).
- **AZ-104 — Microsoft Azure Administrator**: RBAC (module 02), Policy (modules 01, 04), Resource Groups & Tags (modules 00–01), VNets (module 05).
  [Study guide](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/az-104).
- **AZ-500 — Microsoft Azure Security Technologies**: Defender for Cloud (module 03), Key Vault RBAC (module 03), custom RBAC roles (module 02).
  [Study guide](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/az-500).

If you're using this lab as a piece of broader cert prep, pair it with the
[Microsoft Learn paths](https://learn.microsoft.com/en-us/training/) for
the relevant exam — the lab gives you hands-on muscle memory; the Learn
paths give you the breadth.

## Additional Resources

- [CAF — Cloud Adoption Framework](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/) — the umbrella doc Savill cites repeatedly
- [ALZ Bicep accelerator](https://github.com/Azure/ALZ-Bicep) — the production-grade version of what this lab simplifies
- [ALZ PowerShell module](https://github.com/Azure/Azure-Landing-Zones-Library) — alternative tooling
- [Architecture Center — Hub-spoke vs VWan](https://learn.microsoft.com/en-us/azure/architecture/networking/architecture/hub-spoke)
- [Well-Architected Framework](https://learn.microsoft.com/en-us/azure/well-architected/) — the *why* behind landing-zone design choices
- [John Savill's Azure Master Class](https://www.youtube.com/playlist?list=PLlVtbbG169nED0_vMEniWBQjSoxTsBYS3) — the broader series this video belongs to

## Next Steps

- Extend module 04 with a **policy initiative** (exercise 4.4) and assign it at MG scope (real-MG variant).
- Add a **third spoke** to module 05 (exercise 5.2) and force inter-spoke traffic through the firewall.
- Onboard a **second subscription** to your real-MG variant and prove inheritance from a *new* sub joining the hierarchy.
- Replace the lab's audit-only policies with the [ALZ default policy initiative](https://github.com/Azure/ALZ-Bicep/tree/main/infra-as-code/bicep/modules/policy) — a much larger ruleset that ALZ-real ships.
- Layer **Microsoft Sentinel** on top of the Log Analytics workspace from module 03 — a natural next-topic.

If you destroyed the lab and want to replay a specific module, run only
that one and the modules it depends on:
```bash
./scripts/deploy-module.sh 00-foundation
./scripts/deploy-module.sh 03-core-platform
./scripts/deploy-module.sh 04-start-small-alz
```

Have fun. The next time someone says "we should look at landing zones" in
a meeting, you'll be the one with hands on the keyboard.
