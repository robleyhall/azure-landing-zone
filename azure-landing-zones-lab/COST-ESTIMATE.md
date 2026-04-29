# Cost Estimate

Pricing snapshot for **East US** (verify against <https://azure.microsoft.com/pricing>).

## Per-module breakdown

| Module | Resource | SKU | Hourly | Monthly | Pausable? | Free Tier? |
|---|---|---|---|---|---|---|
| 00 | Resource group | — | $0.00 | $0.00 | n/a | ✓ (free) |
| 01 | RG + 2 Policy assignments | — | $0.00 | $0.00 | n/a | ✓ (free) |
| 02 | RG + custom role + custom Policy | — | $0.00 | $0.00 | n/a | ✓ (free) |
| 03 | Log Analytics workspace | PerGB2018 | $0.00 idle | $0–~$2/GB ingested | Lower retention | ✓ first 5 GB/mo |
| 03 | Key Vault | Standard | ~$0.00 idle | ~$0.03/10k ops | n/a | ✓ first 10k ops/mo |
| 03 | Defender for Cloud — VMs | Free | $0.00 | $0.00 | n/a | ✓ (free tier) |
| 04 | 4 RGs + 3 Policy assignments | — | $0.00 | $0.00 | n/a | ✓ (free) |
| 05 | 2 RGs + 2 VNets + 2 peerings | — | $0.00 | $0.00 | n/a | ✓ peering free intra-region |
| 05 | **Optional** Azure Firewall (Standard) | AZFW_VNet | ~$1.25 | ~$900 | Delete to pause | ✗ |
| 05 | **Optional** Firewall public IP | Standard Static | ~$0.005 | ~$3.65 | Pause with FW | ✗ |
| 05 | **Optional** VPN Gateway | VpnGw1 | ~$0.19 | ~$140 | Delete to pause | ✗ |
| 05 | **Optional** VPN Gateway public IP | Standard Static | ~$0.005 | ~$3.65 | Pause with GW | ✗ |

> "Hourly" prices are illustrative; Azure publishes hourly rates that vary by
> region and that change over time. Always verify in the Pricing Calculator
> before committing.

## Totals at a glance

| Configuration | Hourly | Monthly idle |
|---|---|---|
| Modules 00–04 only | **~$0.00** | **~$0** (excluding any data ingestion) |
| Modules 00–05, defaults (no Firewall, no Gateway) | **~$0.00** | **~$0** |
| Modules 00–05, **Firewall on** | **~$1.26** | **~$900** |
| Modules 00–05, **Firewall + VPN Gateway on** | **~$1.45** | **~$1,043** |

## Cost while "paused"

There's no off-switch for the Firewall or VPN Gateway. To stop billing you
must **delete** them. The lab implements pause/resume by toggling
`deployFirewall` / `deployVpnGateway` and redeploying — see
[`scripts/pause-resources.sh`](./scripts/pause-resources.sh) and
[`scripts/resume-resources.sh`](./scripts/resume-resources.sh).

Resources that still cost money even after deletion:
- **Soft-deleted Key Vaults**: $0 directly, but the *name* is reserved for
  7 days (configurable). Purge with `az keyvault purge -n <name>`.
- **Soft-deleted Recovery Services Vaults**: similarly held for 14 days. The
  lab doesn't deploy any, but a reminder if you extend it.
- **Public IPs**: ~$3.65/month even if not attached to anything. The lab's
  default modules don't deploy any standalone public IPs.
- **Log Analytics historical data**: charged per GB for retention beyond
  the first 31 days.

## Recommended study schedule

To keep the lab effectively free:

| Session | Modules | Action at end |
|---|---|---|
| 1 (1.5h) | 00, 01 | Leave deployed — costs $0 |
| 2 (1.5h) | 02 | Leave deployed — costs $0 |
| 3 (1.5h) | 03 | Leave deployed — modest LAW + KV ops costs |
| 4 (1h) | 04 | Leave deployed — costs $0 |
| 5 (2h) | 05 default | Leave deployed — costs $0 |
| 6 (1h) | 05 with Firewall on | **Destroy module 05 at end of session** |

## Set a budget alert

```bash
sub_id=$(az account show --query id -o tsv)
az consumption budget create \
  --budget-name alzlab-monthly-cap \
  --amount 25 \
  --category Cost \
  --time-grain Monthly \
  --start-date "$(date +%Y-%m-01)" \
  --end-date  "$(date -v+1y +%Y-%m-01 2>/dev/null || date -d '+1 year' +%Y-%m-01)" \
  --resource-group-filter "rg-alzlab-*"
```

## Cost-watching commands

```bash
# Run anytime
./scripts/estimate-cost.sh

# Specifically check for the expensive optional resources
az network firewall list --query "[?starts_with(name,'fw-alzlab-')]"
az network vnet-gateway list --query "[?starts_with(name,'vgw-alzlab-')]"
```
