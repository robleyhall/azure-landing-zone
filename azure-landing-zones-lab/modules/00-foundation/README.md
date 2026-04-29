# Module 00 — Foundation

Bootstraps the lab. Establishes the naming convention, the lab tag map, and
the base resource group that every other module references.

## What gets deployed

| Resource | Name pattern | Cost |
|---|---|---|
| Resource Group | `rg-{prefix}-foundation-{suffix}` | $0 |

Tags applied to everything downstream:

```
Lab          = azure-landing-zones
Module       = NN-name
Purpose      = (per-module)
CostCenter   = LabStudy
```

## Deploy

```bash
../../scripts/deploy-module.sh 00-foundation
```

## Outputs (consumed by later modules)

- `prefix`, `suffix`, `location`
- `baseRgName`
- `commonTags`

## Concept link

Resource groups are not security boundaries — they're **lifecycle and governance**
units. We use one RG per module so each can be torn down independently.

[CAF — Resource consistency](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/resource-organization)
