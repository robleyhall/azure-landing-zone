# Azure Landing Zones — Hands-On Lab

A deployable Bicep lab that teaches Azure Landing Zone concepts by building one. Based on John Savill's [*Azure Landing Zones Overview*](https://www.youtube.com/watch?v=mluS8ovuBKg) (2021), updated to use the **modern ALZ accelerator** path (Azure Blueprints, which the video relies on, are [retiring July 11, 2026](https://learn.microsoft.com/en-us/azure/governance/blueprints/overview)).

## What this lab does

You will deploy, in six modules, a working Azure Landing Zone:

1. **Foundation bootstrap** — naming convention, tags, base resource group.
2. **Subscriptions, Resource Groups & Tags** — RG strategy, tag inheritance policy.
3. **Management Groups, RBAC & Policy** — custom roles, policy assignment, audit. Default is single-subscription simulation; a `real-mg/` variant exists for users with tenant elevation.
4. **Core platform resources** — Log Analytics workspace, Defender for Cloud (free tier), Key Vault.
5. **Start-Small Landing Zone** — modern ALZ-lite: foundation policy bundle and the identity / network / management / app RG structure.
6. **Enterprise-Scale Landing Zone** — hub-spoke topology with peered VNets; Azure Firewall and VPN gateway are optional and **off by default** (cost).

## What you'll learn

- How Azure's governance scopes nest: tenant → MG → subscription → RG → resource
- How RBAC and Azure Policy inherit, and how to author custom variants of each
- Why tagging is non-negotiable and how to enforce it via Policy
- The "start small vs. enterprise-scale" decision and what each actually buys you
- How to author Bicep at subscription scope (and, optionally, at MG scope)
- How a hub-spoke topology composes from peered VNets and what each piece costs

## Prerequisites

- An Azure subscription you can deploy to (Pay-as-you-go, MSDN/VS, EA, or paid student. Free trial works for modules 1–4 but module 5's optional Firewall is not free-tier eligible.)
- `az` CLI ≥ 2.60, with `az bicep` installed
- `jq`, `bash`, `curl`
- Owner or Contributor at subscription scope (sufficient for default modules)
- *Optional* for the `real-mg/` variant of module 02 and full module 05: Management Group Contributor at the root MG, **and** Owner with "Access management for Azure resources" elevated at tenant root for one initial role assignment.

Run `./prerequisites/check-prerequisites.sh` to validate your environment.

## Quick start

```bash
# 1. Clone / open this directory
cd azure-landing-zones-lab

# 2. Validate environment
./prerequisites/check-prerequisites.sh

# 3. Authenticate
az login
az account set --subscription "<your-subscription-id>"

# 4. Deploy the foundation, then each module
./scripts/deploy-module.sh 00-foundation
./scripts/deploy-module.sh 01-subscription-governance
# … and so on, or:
./scripts/deploy-all.sh
```

Then open [`LAB-GUIDE.md`](./LAB-GUIDE.md) and work through it module by module.

## Estimated cost & duration

| Item | Value |
|---|---|
| Total deploy time (all modules, no waits) | ~25 min |
| Total guided lab time (deploy + explore + exercises) | ~6–8 hours |
| Cost while idle, modules 1–4 only | **~$0** (free-tier services + policies) |
| Cost while idle, modules 1–5 (no Firewall) | **~$5–8/month** |
| Cost while idle, modules 1–5 with Firewall **on** | **~$30/day** — pause between sessions |

Detailed breakdown: [`COST-ESTIMATE.md`](./COST-ESTIMATE.md).

## Source video

- **Title**: Azure Landing Zones Overview
- **Channel**: John Savill's Technical Training
- **URL**: <https://www.youtube.com/watch?v=mluS8ovuBKg>
- **Duration**: 44:56
- **Recorded**: 2021-05-04

Chapter timestamps are linked from each module's "Source Reference" section in `LAB-GUIDE.md`.

## Microsoft Learn references

- [Cloud Adoption Framework — Ready / Landing Zones](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/)
- [Azure Landing Zones — design areas](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-areas)
- [ALZ Bicep accelerator (GitHub)](https://github.com/Azure/ALZ-Bicep)
- [Enterprise-Scale architecture](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/enterprise-scale/architecture)
- [Azure Policy](https://learn.microsoft.com/en-us/azure/governance/policy/overview)
- [Azure RBAC](https://learn.microsoft.com/en-us/azure/role-based-access-control/overview)
- [Management Groups](https://learn.microsoft.com/en-us/azure/governance/management-groups/overview)
- [Well-Architected Framework](https://learn.microsoft.com/en-us/azure/well-architected/)

## Certification overlap

This lab is not exam prep, but the operational skills it builds touch several Azure certifications:

- **AZ-305** — *Designing Microsoft Azure Infrastructure Solutions* — landing zone design, governance, hub-spoke. [Study guide](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/az-305)
- **AZ-104** — *Microsoft Azure Administrator* — RBAC, Policy, Resource Groups, Tags. [Study guide](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/az-104)
- **AZ-500** — *Microsoft Azure Security Technologies* — Defender for Cloud, Key Vault, RBAC. [Study guide](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/az-500)

## Cleanup

```bash
./scripts/destroy-all.sh
```

See [`CLEANUP.md`](./CLEANUP.md) for residual-cost checks (soft-deleted Key Vaults, orphaned policy assignments, etc.).

## Project layout

```
azure-landing-zones-lab/
├── README.md                  ← you are here
├── ARCHITECTURE.md            ← diagrams + resource inventory
├── COST-ESTIMATE.md           ← per-resource cost table
├── LAB-GUIDE.md               ← the comprehensive walkthrough
├── CLEANUP.md                 ← teardown
├── prerequisites/             ← env-validation scripts
├── modules/                   ← one Bicep module per lab section
│   └── 02-mg-rbac-policy/real-mg/   ← optional MG-scope variant
├── scripts/                   ← deploy / destroy / pause / cost
│   └── validate/              ← per-module validators
├── exercises/                 ← hands-on exercises per module
└── assets/                    ← Mermaid diagrams
```
