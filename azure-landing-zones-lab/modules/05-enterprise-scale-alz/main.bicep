// Module 05 — Enterprise-Scale Landing Zone (ALZ accelerator subset)
// Scope: subscription
// Purpose: Hub-spoke network topology that demonstrates the connectivity
//          subscription pattern in Enterprise-Scale ALZ. By default both
//          Azure Firewall and the VPN Gateway are OFF (cost-sensitive).
targetScope = 'subscription'

@description('Azure region.')
param location string = 'eastus'

@description('Short prefix from module 00.')
param prefix string = 'alzlab'

@description('Random suffix from module 00.')
param suffix string = take(uniqueString(subscription().id, prefix), 5)

@description('Set true to deploy Azure Firewall in the hub. ⚠️ ~$30/day.')
param deployFirewall bool = false

@description('Set true to deploy a VPN Gateway in the hub. ⚠️ ~$1/hr.')
param deployVpnGateway bool = false

@description('Hub VNet address space.')
param hubVnetCidr string = '10.0.0.0/16'

@description('Spoke VNet address space.')
param spokeVnetCidr string = '10.1.0.0/16'

var tags = {
  Lab: 'azure-landing-zones'
  Module: '05-enterprise-scale-alz'
  Purpose: 'Hub-spoke connectivity'
  CostCenter: 'LabStudy'
}

// Connectivity subscription pattern uses a dedicated RG for hub.
resource hubRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: 'rg-${prefix}-connectivity-${suffix}'
  location: location
  tags: tags
}

resource spokeRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: 'rg-${prefix}-app-spoke-${suffix}'
  location: location
  tags: tags
}

module hub 'hub.bicep' = {
  name: 'hub-deploy'
  scope: hubRg
  params: {
    location: location
    prefix: prefix
    suffix: suffix
    hubVnetCidr: hubVnetCidr
    deployFirewall: deployFirewall
    deployVpnGateway: deployVpnGateway
    tags: tags
  }
}

module spoke 'spoke.bicep' = {
  name: 'spoke-deploy'
  scope: spokeRg
  params: {
    location: location
    prefix: prefix
    suffix: suffix
    spokeVnetCidr: spokeVnetCidr
    tags: tags
  }
}

// Hub-to-spoke peering (created in hub RG, references spoke VNet by ID)
module peerHubToSpoke 'peering.bicep' = {
  name: 'peer-hub-to-spoke'
  scope: hubRg
  params: {
    parentVnetName: hub.outputs.hubVnetName
    peerName: 'to-spoke'
    remoteVnetId: spoke.outputs.spokeVnetId
    allowGatewayTransit: deployVpnGateway
    useRemoteGateways: false
  }
}

module peerSpokeToHub 'peering.bicep' = {
  name: 'peer-spoke-to-hub'
  scope: spokeRg
  params: {
    parentVnetName: spoke.outputs.spokeVnetName
    peerName: 'to-hub'
    remoteVnetId: hub.outputs.hubVnetId
    allowGatewayTransit: false
    useRemoteGateways: deployVpnGateway
  }
}

output hubVnetId string = hub.outputs.hubVnetId
output spokeVnetId string = spoke.outputs.spokeVnetId
output firewallPip string = hub.outputs.firewallPip
output vpnGatewayId string = hub.outputs.vpnGatewayId
