# Cleanup

Tear down the lab without leaving residual costs or reserved names.

## Quick path

```bash
./scripts/destroy-all.sh
```

This runs `destroy-module.sh` for each module in **reverse** dependency order,
removes the custom role definition, and lists any soft-deleted Key Vaults
that are still consuming the name.

## Order of destruction (matters!)

1. **Module 05** — VNet peerings, then VNets, then RGs.
   - If Firewall or VPN Gateway are deployed, they delete first (gateway
     teardown can take 10–20 minutes and runs async).
2. **Module 04** — RG deletes (identity, network, management, app01) + audit policy assignments.
3. **Module 03** — Platform RG (Log Analytics + Key Vault soft-delete entry) + Defender pricing tier reset.
4. **Module 02** — Governance RG, custom policy assignment, custom policy definition.
5. **Module 01** — App01 RG, both policy assignments.
6. **Module 00** — Foundation RG.

After all RGs are gone:
7. Custom **role definitions** (must be done after all assignments are removed).
8. Soft-deleted **Key Vault** purge (optional; releases the name immediately).
9. **Real-MG variant**, if deployed: MG-scope policy assignments → MG hierarchy → ensure no subscriptions still nested.

## Residual cost & artifact checklist

Run after destroy-all.sh completes:

```bash
# 1. Any RG still containing alzlab? Should be empty.
az group list --query "[?starts_with(name,'rg-alzlab-')].[name,provisioningState]" -o table

# 2. Any policy assignments left behind?
az policy assignment list --query "[?contains(name,'alzlab') || name=='audit-public-ip' || starts_with(name,'audit-') || starts_with(name,'deny-')].[name,scope]" -o table

# 3. Any custom policy definitions?
az policy definition list --query "[?policyType=='Custom' && name=='deny-public-ip'].[name,displayName]" -o table

# 4. Any custom role definitions?
az role definition list --custom-role-only --query "[?starts_with(roleName,'ALZ Lab Operator')].roleName" -o tsv

# 5. Soft-deleted Key Vaults still reserving names?
az keyvault list-deleted --query "[?starts_with(name,'kv-alzlab-')]" -o table

# 6. Defender for Cloud pricing tier — reset to Free?
az security pricing show --name VirtualMachines --query "[name,pricingTier]" -o tsv

# 7. Lingering public IPs (orphaned by failed Firewall/VPN deletes)
az network public-ip list --query "[?starts_with(name,'pip-alzlab-')].[name,resourceGroup,sku.name,ipConfiguration]" -o table

# 8. Cost Management — confirm no surprises
az consumption usage list \
  --start-date "$(date -v-7d +%Y-%m-%d 2>/dev/null || date -d '7 days ago' +%Y-%m-%d)" \
  --end-date "$(date +%Y-%m-%d)" \
  --query "[?contains(instanceName,'alzlab')] | [].[instanceName,pretaxCost,usageEnd]" -o table 2>/dev/null \
  || echo "(consumption API not available on this subscription type)"
```

## Common deletion failures

| Symptom | Cause | Fix |
|---|---|---|
| `Cannot delete role definition: there are role assignments` | Old assignments on the custom role | `az role assignment list --role 'ALZ Lab Operator (*)'` and delete each, then retry |
| `VaultAlreadyExists` on redeploy | Previous lab run's Key Vault is soft-deleted, name still reserved | `az keyvault purge -n kv-alzlab-<suffix>` |
| `RG delete stuck on Microsoft.Network/azureFirewalls` | Firewall in deleting state | Wait. Firewall deletes can take 10+ min |
| Real-MG variant: `Cannot delete management group with children` | Subscriptions still nested under the MG | Move them out (Portal: *MGs → Move*) before deleting |
| Real-MG variant: policy assignment delete fails | Trying to delete policy *definition* before its assignment | Delete assignments first, then the definition |
| `Cannot delete VNet: subnet still in use` | A subnet has an attached resource (Bastion, NSG, etc.) | Detach or delete the dependent resource first |

## Hard reset

If automated cleanup doesn't work, the nuclear option is to delete
every RG matching the lab prefix:

```bash
az group list --query "[?starts_with(name,'rg-alzlab-')].name" -o tsv \
  | xargs -I{} az group delete --name {} --yes --no-wait
```

Then revisit the residual checklist above.

## After a clean cleanup

```
$ az group list --query "[?starts_with(name,'rg-alzlab-')]" -o tsv
(no output)

$ ./scripts/estimate-cost.sh
... shows no firewall, no gateway, no usage records ...
```

You're back to baseline. Safe to delete the local repo if you're done.
