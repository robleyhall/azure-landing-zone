// Module 02 — Management Groups, RBAC, and Policy (SIMULATED variant)
// Scope: subscription
// Purpose: Without tenant-elevation, simulate MG-style hierarchical governance
//          using subscription-scope policy + a custom role definition.
//
// For the real management-group-scope variant, see ./real-mg/main.bicep
//          (requires Management Group Contributor at root MG).
targetScope = 'subscription'

@description('Azure region for resource groups in this module.')
param location string = 'eastus'

@description('Short prefix from module 00.')
param prefix string = 'alzlab'

@description('Random suffix from module 00.')
param suffix string = take(uniqueString(subscription().id, prefix), 5)

@description('Object ID of a user/group/SP to grant the custom Lab Operator role.')
param labOperatorPrincipalId string = ''

var moduleTags = {
  Lab: 'azure-landing-zones'
  Module: '02-mg-rbac-policy'
  Purpose: 'RBAC + Policy hierarchy (simulated)'
  CostCenter: 'LabStudy'
}

resource governanceRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: 'rg-${prefix}-governance-${suffix}'
  location: location
  tags: moduleTags
}

// --- Custom role: "ALZ Lab Operator" -------------------------------------
// Demonstrates a least-privilege role definition. Allows starting/stopping
// VMs and reading most resources but no writes outside that scope.
resource labOperatorRole 'Microsoft.Authorization/roleDefinitions@2022-04-01' = {
  name: guid(subscription().id, 'alz-lab-operator')
  properties: {
    roleName: 'ALZ Lab Operator (${suffix})'
    description: 'Custom least-privilege role: read all + start/stop VMs.'
    type: 'CustomRole'
    permissions: [
      {
        actions: [
          '*/read'
          'Microsoft.Compute/virtualMachines/start/action'
          'Microsoft.Compute/virtualMachines/restart/action'
          'Microsoft.Compute/virtualMachines/deallocate/action'
        ]
        notActions: []
      }
    ]
    assignableScopes: [
      subscription().id
    ]
  }
}

// Optional role assignment if a principal ID was supplied.
resource labOperatorAssign 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(labOperatorPrincipalId)) {
  name: guid(subscription().id, labOperatorRole.id, labOperatorPrincipalId)
  properties: {
    roleDefinitionId: labOperatorRole.id
    principalId: labOperatorPrincipalId
    principalType: 'User'
  }
}

// --- Custom Policy: deny public-IP creation -----------------------------
// Authored from scratch (vs the built-ins in module 01) to teach the policy
// rule structure: if/then with field/equals/effect.
resource denyPublicIpDef 'Microsoft.Authorization/policyDefinitions@2023-04-01' = {
  name: 'deny-public-ip'
  properties: {
    displayName: 'Deny: public IP address creation'
    description: 'Lab guard-rail. Forces Bastion / private endpoint patterns.'
    policyType: 'Custom'
    mode: 'All'
    policyRule: {
      if: {
        field: 'type'
        equals: 'Microsoft.Network/publicIPAddresses'
      }
      then: {
        effect: 'audit'  // audit-only by default; flip to 'deny' to enforce
      }
    }
  }
}

resource denyPublicIpAssign 'Microsoft.Authorization/policyAssignments@2024-04-01' = {
  name: 'audit-public-ip'
  properties: {
    displayName: 'Audit: public IP creation'
    policyDefinitionId: denyPublicIpDef.id
  }
}

output customRoleId string = labOperatorRole.id
output customPolicyDefId string = denyPublicIpDef.id
output governanceRgName string = governanceRg.name
