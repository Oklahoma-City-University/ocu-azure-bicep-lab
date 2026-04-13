// =============================================================================
// SQL Server Module
// Provisions an Azure SQL Server (logical server)
// =============================================================================

@description('Azure region for the resource.')
param location string

@description('Name of the SQL Server.')
param sqlServerName string

@description('SQL Server administrator login name.')
param sqlAdminLogin string

@description('SQL Server administrator password.')
@secure()
param sqlAdminPassword string

resource sqlServer 'Microsoft.Sql/servers@2022-05-01-preview' = {
  name:     sqlServerName
  location: location
  properties: {
    administratorLogin:         sqlAdminLogin
    administratorLoginPassword: sqlAdminPassword
    version:                    '12.0'
    publicNetworkAccess:        'Disabled'
    minimalTlsVersion:          '1.2'
  }
}

// =============================================================================
// OUTPUTS
// =============================================================================

@description('Resource ID of the SQL Server.')
output id string = sqlServer.id

@description('Name of the SQL Server.')
output name string = sqlServer.name

@description('Fully-qualified domain name of the SQL Server.')
output fullyQualifiedDomainName string = sqlServer.properties.fullyQualifiedDomainName
