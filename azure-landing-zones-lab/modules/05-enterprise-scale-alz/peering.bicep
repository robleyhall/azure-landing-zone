// VNet peering helper. Reusable for both directions.
@description('Local VNet name (the parent of this peering).')
param parentVnetName string

@description('Short peer name e.g. "to-hub" / "to-spoke".')
param peerName string

@description('Resource ID of the remote VNet.')
param remoteVnetId string

@description('Allow this peering to be used by a remote gateway.')
param allowGatewayTransit bool = false

@description('Use the remote VNet\'s gateway (mutually exclusive with allowGatewayTransit on this side).')
param useRemoteGateways bool = false

resource peering 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2024-03-01' = {
  name: '${parentVnetName}/${peerName}'
  properties: {
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: true
    allowGatewayTransit: allowGatewayTransit
    useRemoteGateways: useRemoteGateways
    remoteVirtualNetwork: { id: remoteVnetId }
  }
}
