using 'main.bicep'

param location = 'eastus'
param prefix = 'alzlab'
// ⚠️ Both of these are EXPENSIVE. Leave false unless you're actively exercising them.
param deployFirewall = false
param deployVpnGateway = false
param hubVnetCidr = '10.0.0.0/16'
param spokeVnetCidr = '10.1.0.0/16'
