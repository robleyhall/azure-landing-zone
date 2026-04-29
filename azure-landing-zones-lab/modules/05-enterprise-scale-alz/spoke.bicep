// Spoke VNet for an application landing zone.
@description('Region.')
param location string
param prefix string
param suffix string
param spokeVnetCidr string
param tags object

resource spokeVnet 'Microsoft.Network/virtualNetworks@2024-03-01' = {
  name: 'vnet-${prefix}-spoke-app01-${suffix}'
  location: location
  tags: tags
  properties: {
    addressSpace: { addressPrefixes: [ spokeVnetCidr ] }
    subnets: [
      {
        name: 'snet-app'
        properties: { addressPrefix: cidrSubnet(spokeVnetCidr, 24, 0) }
      }
      {
        name: 'snet-data'
        properties: { addressPrefix: cidrSubnet(spokeVnetCidr, 24, 1) }
      }
    ]
  }
}

output spokeVnetId string = spokeVnet.id
output spokeVnetName string = spokeVnet.name
