// Module 04 — Start-Small Landing Zone (modern ALZ-lite)
// Scope: subscription
// Purpose: Reproduce, with current tooling, what the "CAF Foundation Blueprint"
//          used to give you (the blueprint product is retiring 2026-07-11).
//          We stamp out the canonical RG layout (identity / network / management /
//          app01) plus a small bundle of "starter" policies.
targetScope = 'subscription'

@description('Azure region.')
param location string = 'eastus'

@description('Short prefix from module 00.')
param prefix string = 'alzlab'

@description('Random suffix from module 00.')
param suffix string = take(uniqueString(subscription().id, prefix), 5)

var rgs = [
  { purpose: 'identity',   tag: 'Identity workloads (DCs, AAD DS, etc.)' }
  { purpose: 'network',    tag: 'Hub VNet, NSGs, peering — see module 05' }
  { purpose: 'management', tag: 'Monitoring + automation' }
  { purpose: 'app01',      tag: 'First application landing zone' }
]

var sharedTags = {
  Lab: 'azure-landing-zones'
  Module: '04-start-small-alz'
  Purpose: 'Modern ALZ-lite RG layout + starter policies'
  CostCenter: 'LabStudy'
}

resource startSmallRgs 'Microsoft.Resources/resourceGroups@2024-03-01' = [for rg in rgs: {
  name: 'rg-${prefix}-${rg.purpose}-${suffix}'
  location: location
  tags: union(sharedTags, { Layer: rg.purpose, Description: rg.tag })
}]

// --- Starter policy bundle -----------------------------------------------
// Mirrors what the CAF Foundation Blueprint historically applied.
// All assignments are AUDIT (visibility only) so the lab is non-destructive.

// Built-in: secure transfer to storage accounts should be enabled
var secureStoragePolicy = '/providers/Microsoft.Authorization/policyDefinitions/404c3081-a854-4457-ae30-26a93ef643f9'
// Built-in: storage accounts should disallow public access
var disallowPublicBlob = '/providers/Microsoft.Authorization/policyDefinitions/4fa4b6c0-31ca-4c0d-b10d-24b96f62a751'
// Built-in: deploy network watcher (DeployIfNotExists)
var deployNetworkWatcher = '/providers/Microsoft.Authorization/policyDefinitions/a9b99dd8-06c5-4317-8629-9d86a3c6e7d9'

resource secureStorageAssign 'Microsoft.Authorization/policyAssignments@2024-04-01' = {
  name: 'audit-secure-storage'
  properties: {
    displayName: 'Audit: storage requires HTTPS'
    policyDefinitionId: secureStoragePolicy
  }
}

resource disallowPublicBlobAssign 'Microsoft.Authorization/policyAssignments@2024-04-01' = {
  name: 'audit-no-public-blob'
  properties: {
    displayName: 'Audit: storage disallows public blob access'
    policyDefinitionId: disallowPublicBlob
  }
}

// DeployIfNotExists requires a managed identity + role assignment to remediate.
// We deploy it as audit-only (skipping the system-assigned identity wiring) so
// no remediation runs automatically — keeping the lab safe and predictable.
resource networkWatcherAssign 'Microsoft.Authorization/policyAssignments@2024-04-01' = {
  name: 'audit-network-watcher'
  properties: {
    displayName: 'Audit: Network Watcher present per region'
    policyDefinitionId: deployNetworkWatcher
    enforcementMode: 'DoNotEnforce' // audit-mode-equivalent for DINE
  }
}

output identityRgName string   = startSmallRgs[0].name
output networkRgName string    = startSmallRgs[1].name
output managementRgName string = startSmallRgs[2].name
output app01RgName string      = startSmallRgs[3].name
