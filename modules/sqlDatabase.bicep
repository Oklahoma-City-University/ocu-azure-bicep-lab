// =============================================================================
// SQL Database Module
// Provisions an Azure SQL Database within a SQL Server
// =============================================================================

@description('Azure region for the resource.')
param location string

@description('Name of the SQL Database.')
param sqlDatabaseName string

@description('Azure SQL Database SKU name.')
param sqlDatabaseSku string

@description('Name of the parent SQL Server.')
param sqlServerName string

resource sqlServer 'Microsoft.Sql/servers@2022-05-01-preview' existing = {
  name: sqlServerName
}

resource sqlDatabase 'Microsoft.Sql/servers/databases@2022-05-01-preview' = {
  parent:   sqlServer
  name:     sqlDatabaseName
  location: location
  sku: {
    name: sqlDatabaseSku
    tier: (sqlDatabaseSku == 'Basic') ? 'Basic' : (startsWith(sqlDatabaseSku, 'GP_S') ? 'GeneralPurpose' : 'Standard')
  }
  properties: {
    collation:    'SQL_Latin1_General_CP1_CI_AS'
    maxSizeBytes: 2147483648  // 2 GB — suitable for dev/class workloads
  }
}

// =============================================================================
// OUTPUTS
// =============================================================================

@description('Resource ID of the SQL Database.')
output id string = sqlDatabase.id

@description('Name of the SQL Database.')
output name string = sqlDatabase.name
