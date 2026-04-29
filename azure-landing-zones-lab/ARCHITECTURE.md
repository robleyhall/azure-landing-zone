# Architecture

This lab assembles a complete Azure Landing Zone in six modules that build
on each other. Each module deploys into one or more dedicated resource
groups so individual modules can be torn down without affecting the others.

## Overall topology

```mermaid
flowchart TB
  subgraph Subscription
    direction TB
    M00[Module 00<br/>foundation RG]
    M01[Module 01<br/>governance policies + app01 RG]
    M02[Module 02<br/>custom RBAC + custom Policy]
    M03[Module 03<br/>Log Analytics + Key Vault + Defender free]
    M04[Module 04<br/>identity / network / mgmt / app01 RGs<br/>+ starter audit policies]
    M05[Module 05<br/>hub VNet + spoke VNet + peering<br/>+ optional Firewall/VPN]
  end
  M00 --> M01 & M02 & M03
  M03 --> M04
  M04 --> M05
```

> Source: [`assets/architecture-overview.mmd`](./assets/architecture-overview.mmd) — open in VS Code with the Mermaid extension or paste into <https://mermaid.live>.

## Resource inventory

| Module | Resource | Type | Why |
|---|---|---|---|
| 00 | `rg-alzlab-foundation-*` | RG | Shared metadata / outputs only |
| 01 | `rg-alzlab-app01-*` | RG | First "workload" RG |
| 01 | `audit-inherit-costcenter` | policyAssignment | Surfaces missing CostCenter tags |
| 01 | `deny-disallowed-locations` | policyAssignment | Region guard rail (deny effect) |
| 02 | `rg-alzlab-governance-*` | RG | Holds future custom-policy artefacts |
| 02 | `ALZ Lab Operator (suffix)` | roleDefinition | Custom least-privilege role |
| 02 | `deny-public-ip` | policyDefinition | Custom-authored, audit effect |
| 02 | `audit-public-ip` | policyAssignment | Wires the custom policy to the sub |
| 03 | `rg-alzlab-platform-*` | RG | Shared services |
| 03 | `log-alzlab-platform-*` | Log Analytics workspace | PerGB2018, 30d retention |
| 03 | `kv-alzlab-*` | Key Vault | RBAC-auth, soft-delete 7d |
| 03 | Defender for Cloud / VirtualMachines | pricings | Free tier (visibility only) |
| 04 | `rg-alzlab-identity-*` | RG | Identity workloads |
| 04 | `rg-alzlab-network-*` | RG | Networking — used by module 05 |
| 04 | `rg-alzlab-management-*` | RG | Monitoring & automation |
| 04 | `rg-alzlab-app01-*` (re-confirmed) | RG | First app landing zone |
| 04 | `audit-secure-storage` | policyAssignment | HTTPS-only enforcement (audit) |
| 04 | `audit-no-public-blob` | policyAssignment | No anonymous blob (audit) |
| 04 | `audit-network-watcher` | policyAssignment | Network Watcher present (audit) |
| 05 | `rg-alzlab-connectivity-*` | RG | Hub container |
| 05 | `rg-alzlab-app-spoke-*` | RG | Spoke container |
| 05 | `vnet-alzlab-hub-*` | VNet | 10.0.0.0/16, subnets: Firewall, Gateway, shared-services |
| 05 | `vnet-alzlab-spoke-app01-*` | VNet | 10.1.0.0/16, subnets: app, data |
| 05 | `to-spoke` / `to-hub` | virtualNetworkPeerings | Bidirectional, intra-region (free) |
| 05 | `fw-alzlab-hub-*` | Azure Firewall | **Optional**, off by default |
| 05 | `vgw-alzlab-hub-*` | VPN Gateway | **Optional**, off by default |

## Dependency map

```mermaid
graph LR
  M00 --> M01
  M00 --> M02
  M00 --> M03
  M03 --> M04
  M04 --> M05
```

Module 02's optional `real-mg/` variant is independent of the rest; it
deploys at MG scope and creates a sibling MG hierarchy.

## Network topology (module 05)

```mermaid
flowchart LR
  subgraph Hub[Hub VNet 10.0.0.0/16]
    AFS[AzureFirewallSubnet /26]
    GWS[GatewaySubnet /27]
    SHS[snet-shared-services /24]
  end
  subgraph Spk[Spoke VNet 10.1.0.0/16]
    SAP[snet-app /24]
    SDA[snet-data /24]
  end
  Hub <--> Spk
```

⚠️ **Peering is non-transitive.** If you add `app02` later, its spoke does
**not** automatically reach `app01` through the hub. Force traffic through
a Firewall (or NVA) with UDRs on the spoke subnets to make spoke-to-spoke work.

## Scope discipline

| Scope | Used by | Tooling |
|---|---|---|
| `tenant` | (not used by default) | — |
| `managementGroup` | Module 02 `real-mg/` variant only | `az deployment mg create` |
| `subscription` | Modules 00–05 default | `az deployment sub create` |
| `resourceGroup` | Inner Bicep modules of 03 + 05 | implicit via `scope: <rg>` in Bicep |

Every `targetScope` declaration is at the top of each Bicep file. If you
fork this lab and start mixing scopes, keep that discipline.

## Per-module diagrams

- [`assets/section-maps/01-subscription-governance.mmd`](./assets/section-maps/01-subscription-governance.mmd)
- [`assets/section-maps/02-mg-rbac-policy.mmd`](./assets/section-maps/02-mg-rbac-policy.mmd)
- [`assets/section-maps/03-core-platform.mmd`](./assets/section-maps/03-core-platform.mmd)
- [`assets/section-maps/04-start-small-alz.mmd`](./assets/section-maps/04-start-small-alz.mmd)
- [`assets/section-maps/05-enterprise-scale-alz.mmd`](./assets/section-maps/05-enterprise-scale-alz.mmd)
