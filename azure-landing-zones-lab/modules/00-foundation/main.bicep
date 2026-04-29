// Module 00 — Foundation
// Scope: subscription
// Purpose: Establishes the lab's resource group, naming convention,
//          and base tag map. Everything downstream depends on these outputs.
targetScope = 'subscription'

@description('Azure region for all lab resources.')
param location string = 'eastus'

@description('Short prefix used in every resource name. ≤6 chars, lowercase.')
@minLength(2)
@maxLength(6)
param prefix string = 'alzlab'

@description('Random/unique suffix appended to globally-unique resources.')
param suffix string = take(uniqueString(subscription().id, prefix), 5)

@description('Cost center tag value. Used by policy in module 01.')
param costCenter string = 'LabStudy'

var commonTags = {
  Lab: 'azure-landing-zones'
  Module: '00-foundation'
  Purpose: 'Foundation resource group + naming'
  CostCenter: costCenter
}

resource baseRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: 'rg-${prefix}-foundation-${suffix}'
  location: location
  tags: commonTags
}

output prefix string = prefix
output suffix string = suffix
output location string = location
output baseRgName string = baseRg.name
output commonTags object = commonTags
