// Hub VNet with optional Firewall + VPN Gateway.
// Scope: resourceGroup (the connectivity RG).
@description('Region.')
param location string

@description('Naming prefix.')
param prefix string

@description('Naming suffix.')
param suffix string

@description('Hub VNet CIDR.')
param hubVnetCidr string

@description('Deploy Azure Firewall? Cost: ~$30/day.')
param deployFirewall bool

@description('Deploy VPN Gateway? Cost: ~$1/hr.')
param deployVpnGateway bool

@description('Tags.')
param tags object

resource hubVnet 'Microsoft.Network/virtualNetworks@2024-03-01' = {
  name: 'vnet-${prefix}-hub-${suffix}'
  location: location
  tags: tags
  properties: {
    addressSpace: { addressPrefixes: [ hubVnetCidr ] }
    subnets: [
      {
        name: 'AzureFirewallSubnet'
        properties: { addressPrefix: cidrSubnet(hubVnetCidr, 26, 0) } // /26 required by AzureFirewall
      }
      {
        name: 'GatewaySubnet'
        properties: { addressPrefix: cidrSubnet(hubVnetCidr, 27, 2) } // /27 minimum recommended
      }
      {
        name: 'snet-shared-services'
        properties: { addressPrefix: cidrSubnet(hubVnetCidr, 24, 1) }
      }
    ]
  }
}

// --- Optional: Azure Firewall ------------------------------------------
resource fwPip 'Microsoft.Network/publicIPAddresses@2024-03-01' = if (deployFirewall) {
  name: 'pip-${prefix}-fw-${suffix}'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
}

resource firewall 'Microsoft.Network/azureFirewalls@2024-03-01' = if (deployFirewall) {
  name: 'fw-${prefix}-hub-${suffix}'
  location: location
  tags: tags
  properties: {
    sku: {
      name: 'AZFW_VNet'
      tier: 'Standard'
    }
    ipConfigurations: [
      {
        name: 'fw-ipcfg'
        properties: {
          subnet: { id: '${hubVnet.id}/subnets/AzureFirewallSubnet' }
          publicIPAddress: { id: fwPip.id }
        }
      }
    ]
  }
}

// --- Optional: VPN Gateway --------------------------------------------
resource gwPip 'Microsoft.Network/publicIPAddresses@2024-03-01' = if (deployVpnGateway) {
  name: 'pip-${prefix}-gw-${suffix}'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
}

resource vpnGw 'Microsoft.Network/virtualNetworkGateways@2024-03-01' = if (deployVpnGateway) {
  name: 'vgw-${prefix}-hub-${suffix}'
  location: location
  tags: tags
  properties: {
    gatewayType: 'Vpn'
    vpnType: 'RouteBased'
    sku: {
      name: 'VpnGw1'
      tier: 'VpnGw1'
    }
    ipConfigurations: [
      {
        name: 'vpngw-ipcfg'
        properties: {
          subnet: { id: '${hubVnet.id}/subnets/GatewaySubnet' }
          publicIPAddress: { id: gwPip.id }
        }
      }
    ]
  }
}

output hubVnetId string = hubVnet.id
output hubVnetName string = hubVnet.name
output firewallPip string = deployFirewall ? fwPip.properties.ipAddress : ''
output vpnGatewayId string = deployVpnGateway ? vpnGw.id : ''
