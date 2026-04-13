// =============================================================================
// Virtual Network Module
// Provisions a VNet with two subnets, a private endpoint for SQL Server,
// a private DNS zone, and the DNS plumbing to resolve SQL over the VNet.
// =============================================================================

@description('Azure region for the resource.')
param location string

@description('Short globally-unique lowercase prefix used to name resources.')
param appName string

@description('Resource ID of the SQL Server (target for the private endpoint).')
param sqlServerId string

// ---------------------------------------------------------------------------
// VIRTUAL NETWORK + SUBNETS
// ---------------------------------------------------------------------------

resource vnet 'Microsoft.Network/virtualNetworks@2023-05-01' = {
  name:     'vnet-${appName}'
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [ '10.0.0.0/16' ]
    }
    subnets: [
      {
        name: 'snet-app'
        properties: {
          addressPrefix: '10.0.1.0/24'
          delegations: [
            {
              name: 'delegation-web'
              properties: {
                serviceName: 'Microsoft.Web/serverFarms'
              }
            }
          ]
        }
      }
      {
        name: 'snet-sql'
        properties: {
          addressPrefix: '10.0.2.0/24'
        }
      }
    ]
  }
}

// ---------------------------------------------------------------------------
// SQL PRIVATE ENDPOINT
// ---------------------------------------------------------------------------

resource sqlPrivateEndpoint 'Microsoft.Network/privateEndpoints@2023-05-01' = {
  name:     'pe-sql-${appName}'
  location: location
  properties: {
    subnet: {
      id: vnet.properties.subnets[1].id   // snet-sql
    }
    privateLinkServiceConnections: [
      {
        name: 'plsc-sql'
        properties: {
          privateLinkServiceId: sqlServerId
          groupIds: [ 'sqlServer' ]
        }
      }
    ]
  }
}

// ---------------------------------------------------------------------------
// PRIVATE DNS ZONE  (privatelink.database.windows.net)
// ---------------------------------------------------------------------------

resource privateDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name:     'privatelink.database.windows.net'
  location: 'global'
}

resource vnetLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: privateDnsZone
  name:   'link-${appName}'
  location: 'global'
  properties: {
    virtualNetwork: {
      id: vnet.id
    }
    registrationEnabled: false
  }
}

resource dnsZoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2023-05-01' = {
  parent: sqlPrivateEndpoint
  name:   'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'sql'
        properties: {
          privateDnsZoneId: privateDnsZone.id
        }
      }
    ]
  }
}

// =============================================================================
// OUTPUTS
// =============================================================================

@description('Resource ID of the Virtual Network.')
output vnetId string = vnet.id

@description('Name of the Virtual Network.')
output vnetName string = vnet.name

@description('Resource ID of the App Service integration subnet (snet-app).')
output appSubnetId string = vnet.properties.subnets[0].id
