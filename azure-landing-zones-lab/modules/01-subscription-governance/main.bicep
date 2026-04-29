// Module 01 — Subscription Governance
// Scope: subscription
// Purpose: RG strategy + tag inheritance/audit policy at subscription scope.
//          Demonstrates how Policy lives ABOVE individual resources.
targetScope = 'subscription'

@description('Azure region for resource groups in this module.')
param location string = 'eastus'

@description('Short prefix from module 00.')
param prefix string = 'alzlab'

@description('Random suffix from module 00.')
param suffix string = take(uniqueString(subscription().id, prefix), 5)

@description('CostCenter tag value to inherit onto resources missing it.')
param costCenter string = 'LabStudy'

var moduleTags = {
  Lab: 'azure-landing-zones'
  Module: '01-subscription-governance'
  Purpose: 'RG strategy and tag governance'
  CostCenter: costCenter
}

// Per-app RG — demonstrates the "one workload, one RG" pattern Savill calls out.
resource appRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: 'rg-${prefix}-app01-${suffix}'
  location: location
  tags: moduleTags
}

// --- Tag-governance policy (audit-only) ----------------------------------
// Built-in policy: "Inherit a tag from the resource group if missing"
// Definition ID is a stable GUID owned by Microsoft.
var inheritTagPolicyDefId = '/providers/Microsoft.Authorization/policyDefinitions/ea3f2387-9b95-492a-a190-fcdc54f7b070'

// Audit-only assignment so the lab is non-destructive even if existing
// resources don't have the tag yet. Switch to 'modify' for enforcement.
resource inheritCostCenterAssignment 'Microsoft.Authorization/policyAssignments@2024-04-01' = {
  name: 'audit-inherit-costcenter'
  properties: {
    displayName: 'Audit: Inherit CostCenter tag from RG'
    description: 'Educational assignment. Surfaces resources missing CostCenter so you can fix them.'
    policyDefinitionId: inheritTagPolicyDefId
    parameters: {
      tagName: { value: 'CostCenter' }
    }
    enforcementMode: 'Default'
  }
}

// Built-in policy: "Allowed locations" — guard rail per Savill at 09:31.
var allowedLocationsPolicyDefId = '/providers/Microsoft.Authorization/policyDefinitions/e56962a6-4747-49cd-b67b-bf8b01975c4c'

resource allowedLocationsAssignment 'Microsoft.Authorization/policyAssignments@2024-04-01' = {
  name: 'deny-disallowed-locations'
  properties: {
    displayName: 'Deny: resources outside approved regions'
    policyDefinitionId: allowedLocationsPolicyDefId
    parameters: {
      listOfAllowedLocations: { value: [ location, 'global' ] }
    }
    enforcementMode: 'Default'
  }
}

output appRgName string = appRg.name
output inheritAssignmentId string = inheritCostCenterAssignment.id
output allowedLocationsAssignmentId string = allowedLocationsAssignment.id
