// Module 02 (real-MG variant) — Management Groups, RBAC, and Policy
// Scope: management group (DEPLOY ONLY IF YOU HAVE root-MG Contributor)
//
// Creates a small MG hierarchy under your root, plus an MG-scope custom
// policy initiative + assignment. Demonstrates the inheritance Savill draws.
//
// Deployment:
//   az deployment mg create \
//     --management-group-id <root-mg-id> \
//     --location eastus \
//     --template-file main.bicep \
//     --parameters main.bicepparam
//
// Cleanup ordering matters: assignments → MG hierarchy → role definitions.
targetScope = 'managementGroup'

@description('Short prefix from module 00 (used to namespace MGs so multiple students can coexist).')
param prefix string = 'alzlab'

@description('Suffix to keep MG names unique.')
param suffix string = take(uniqueString(managementGroup().id, prefix), 5)

@description('The parent MG under which the lab hierarchy is created. Defaults to current.')
param parentMgId string = managementGroup().id

// Two-tier MG hierarchy mirroring the Enterprise-Scale "Platform / Landing Zones" split.
resource platformMg 'Microsoft.Management/managementGroups@2023-04-01' = {
  scope: tenant()
  name: 'mg-${prefix}-platform-${suffix}'
  properties: {
    displayName: 'ALZ Lab — Platform'
    details: {
      parent: { id: parentMgId }
    }
  }
}

resource lzMg 'Microsoft.Management/managementGroups@2023-04-01' = {
  scope: tenant()
  name: 'mg-${prefix}-landingzones-${suffix}'
  properties: {
    displayName: 'ALZ Lab — Landing Zones'
    details: {
      parent: { id: parentMgId }
    }
  }
}

// Built-in: require a tag and its value on resource groups
var requireTagPolicyId = '/providers/Microsoft.Authorization/policyDefinitions/96670d01-0a4d-4649-9c89-2d3abc0a5025'

resource requireCostCenter 'Microsoft.Authorization/policyAssignments@2024-04-01' = {
  name: 'require-costcenter'
  properties: {
    displayName: 'Require: CostCenter tag on RGs'
    policyDefinitionId: requireTagPolicyId
    parameters: {
      tagName:  { value: 'CostCenter' }
      tagValue: { value: 'LabStudy' }
    }
  }
}

output platformMgName string = platformMg.name
output lzMgName string = lzMg.name
