// Module 03 — Core Platform Resources
// Scope: subscription
// Purpose: Stand up the "shared services" Savill mentions at 14:10:
//          Log Analytics Workspace, Defender for Cloud (free tier),
//          and a Key Vault with RBAC-based access.
targetScope = 'subscription'

@description('Azure region.')
param location string = 'eastus'

@description('Short prefix from module 00.')
param prefix string = 'alzlab'

@description('Random suffix from module 00.')
param suffix string = take(uniqueString(subscription().id, prefix), 5)

var moduleTags = {
  Lab: 'azure-landing-zones'
  Module: '03-core-platform'
  Purpose: 'Shared platform: monitoring, security, secrets'
  CostCenter: 'LabStudy'
}

resource platformRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: 'rg-${prefix}-platform-${suffix}'
  location: location
  tags: moduleTags
}

module platform 'platform.bicep' = {
  name: 'core-platform-deploy'
  scope: platformRg
  params: {
    location: location
    prefix: prefix
    suffix: suffix
    tags: moduleTags
  }
}

// Defender for Cloud free tier (a.k.a. "Foundational CSPM") on for VMs.
// Setting pricingTier=Free is non-billing; this enables visibility only.
resource defenderForServers 'Microsoft.Security/pricings@2024-01-01' = {
  name: 'VirtualMachines'
  properties: {
    pricingTier: 'Free'
  }
}

output workspaceId string = platform.outputs.workspaceId
output keyVaultName string = platform.outputs.keyVaultName
output keyVaultUri string = platform.outputs.keyVaultUri
