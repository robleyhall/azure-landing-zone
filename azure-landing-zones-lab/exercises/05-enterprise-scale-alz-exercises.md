# Exercises — Module 05: Enterprise-Scale (hub-spoke)

> Prereq: module 05 deployed (Firewall/VPN off by default).

## 🟢 Exercise 5.1 — Confirm peering is bidirectional

**Objective**: Both peerings must be `Connected`. If only one direction
shows `Initiated`, traffic doesn't flow.

```bash
hub_rg=$(az group list --query "[?contains(name,'connectivity')].name | [0]" -o tsv)
spk_rg=$(az group list --query "[?contains(name,'app-spoke')].name | [0]"   -o tsv)
hub_v=$(az network vnet list -g "$hub_rg" --query "[0].name" -o tsv)
spk_v=$(az network vnet list -g "$spk_rg" --query "[0].name" -o tsv)

az network vnet peering list -g "$hub_rg" --vnet-name "$hub_v" -o table
az network vnet peering list -g "$spk_rg" --vnet-name "$spk_v" -o table
```

**Success criteria**: Both `peeringState` columns read `Connected`.

---

## 🟢 Exercise 5.2 — Plan a third spoke

**Objective**: On paper (or in a comment in `main.bicep`), describe how you
would add a second app spoke (`app02`) without conflicting CIDRs and with
both directions of peering to the hub.

**Success criteria**: You document:
- A non-overlapping CIDR (e.g. `10.2.0.0/16`)
- New RG `rg-alzlab-app02-spoke-{suffix}`
- Two new peerings (hub→app02, app02→hub)
- Why peerings are NOT transitive (app01 ↔ app02 won't route through the
  hub unless the hub runs a Firewall or NVA with UDRs forcing the path)

---

## 🟡 Exercise 5.3 — Add a NSG to the spoke app subnet

**Objective**: Block all inbound except port 443 from the hub's
`shared-services` subnet.

Hints:
- `Microsoft.Network/networkSecurityGroups` resource
- A rule with `sourceAddressPrefix` = the hub's subnet CIDR (`10.0.1.0/24`),
  `destinationPortRange: '443'`, `protocol: Tcp`, `access: Allow`, priority `100`.
- Default deny-all-inbound is implicit at priority `65500`. Don't override it.
- Associate the NSG to the subnet via `subnets[].properties.networkSecurityGroup`.

**Success criteria**: `az network nsg rule list` shows your rule plus the
default rules. You can articulate why an explicit *deny* rule is unnecessary.

---

## 🔴 Exercise 5.4 — Operational scenario: turn on the Firewall, route through it, then turn it off

**Scenario**: A red-team exercise needs east-west traffic inspection for
24 hours. After the exercise, costs must drop back to baseline.

**Task**:
1. Edit `main.bicepparam`: `deployFirewall = true`. Redeploy.
2. Force the spoke's outbound traffic through the firewall:
   - Create a route table in the spoke RG with a `0.0.0.0/0 → VirtualAppliance`
     route whose `nextHopIpAddress` is the firewall's private IP.
   - Associate the route table to `snet-app`.
3. Verify by SSH'ing or curling from a test VM in the spoke and confirming the
   source IP at the destination is the firewall's *public* IP, not the VM's.
4. After the exercise, set `deployFirewall = false`, redeploy. Confirm the
   firewall **and** its public IP are gone.
5. Confirm cost via `./scripts/estimate-cost.sh`.

**Success criteria**: Firewall deployed, traffic confirmed routing through
it (egress IP changes), firewall destroyed cleanly, daily cost drops back
to ~$0.

⚠️ Set a calendar reminder to flip the flag back. Forgetting costs ~$30/day.

---

## 🔴 Exercise 5.5 — Operational scenario: VWan as alternative

**Scenario**: Your manager asks why we're using hub-spoke instead of Virtual WAN.

**Task**: Write a 1-page comparison covering:
- Cost (VWan hub minimum spend vs. hub-spoke baseline)
- What VWan gives you for free (transitive routing, Branch-to-Branch)
- What hub-spoke lets you control that VWan abstracts away (UDRs at hub, Firewall placement)
- A recommendation for a hypothetical 50-spoke org with sites in 8 regions

**Success criteria**: Reasoning is grounded in the
[Architecture Center comparison](https://learn.microsoft.com/en-us/azure/architecture/networking/architecture/hub-spoke)
and the cost differences are correct (VWan hubs run ~$365/month each minimum;
hub-spoke costs only the explicit components you deploy).
