# Module 05 — Enterprise-Scale Landing Zone (subset)

The modern, deployable subset of what Savill describes at **30:14–42:33**:
the connectivity / hub-spoke pattern that the Enterprise-Scale ALZ stands
up across multiple subscriptions. We keep it in one subscription for the
lab, with two RGs to mirror the *connectivity sub* / *application
landing-zone sub* split.

## What gets deployed (default)

| Resource | Purpose | Cost (eastus) |
|---|---|---|
| `rg-{prefix}-connectivity-{suffix}` | Hub container | $0 |
| `rg-{prefix}-app-spoke-{suffix}` | Spoke container | $0 |
| Hub VNet `10.0.0.0/16` | with `AzureFirewallSubnet`, `GatewaySubnet`, `snet-shared-services` | $0 |
| Spoke VNet `10.1.0.0/16` | with `snet-app`, `snet-data` | $0 |
| Hub↔Spoke peerings (both directions) | Connectivity | $0 (peering is free intra-region; data egress charged) |

## Optional (off by default — cost!)

| Resource | Param | Cost (eastus) |
|---|---|---|
| Azure Firewall (Standard) | `deployFirewall = true` | **~$1.25/hr ≈ $30/day** |
| VPN Gateway (VpnGw1) | `deployVpnGateway = true` | **~$0.19/hr ≈ $4.50/day** |
| Public IPs for the above | (auto with each) | ~$0.005/hr each |

These are gated behind explicit booleans in `main.bicepparam`. **Do not flip
them on without setting a reminder to tear down.**

## Deploy

```bash
../../scripts/deploy-module.sh 05-enterprise-scale-alz
```

To turn the Firewall on for an exercise, edit `main.bicepparam` and set
`deployFirewall = true`, redeploy, complete the exercise, then flip it
back off and redeploy (Bicep deletes the resource on the next pass).

## Verify

```bash
# Both VNets created
az network vnet list --query "[?starts_with(name,'vnet-alzlab-')].[name,addressSpace.addressPrefixes[0]]" -o table

# Peering state — both directions should show 'Connected'
az network vnet peering list -g rg-alzlab-connectivity-* --vnet-name vnet-alzlab-hub-* -o table
az network vnet peering list -g rg-alzlab-app-spoke-*    --vnet-name vnet-alzlab-spoke-app01-* -o table
```

## 📖 Deep dive: VWan vs. hub-spoke

Savill discusses both. We chose hub-spoke for the lab because it composes
from primitives you can read end-to-end. The VWan variant would replace
the hub VNet+Firewall+Gateway with a `Microsoft.Network/virtualWans`
resource — same architectural intent, less code, but a managed-service
black box for learning. See [Architecture Center — VWan vs. hub-spoke](https://learn.microsoft.com/en-us/azure/architecture/networking/architecture/hub-spoke).
