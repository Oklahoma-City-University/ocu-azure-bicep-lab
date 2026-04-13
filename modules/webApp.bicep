// =============================================================================
// Web App Module
// Provisions an App Service for .NET back-end API
// =============================================================================

@description('Azure region for the resource.')
param location string

@description('Name of the App Service (Web App).')
param webAppName string

@description('Resource ID of the App Service Plan.')
param appServicePlanId string

@description('App Service Plan SKU (for AlwaysOn determination).')
param appServicePlanSku string

@description('Static Web App hostname for CORS.')
param staticWebAppHostname string

@description('SQL Server FQDN.')
param sqlServerFqdn string

@description('SQL database name.')
param sqlDatabaseName string

@description('SQL admin login.')
param sqlAdminLogin string

@description('SQL admin password.')
@secure()
param sqlAdminPassword string

@description('Resource ID of the VNet integration subnet (delegated to Microsoft.Web/serverFarms).')
param appSubnetId string

var sqlConnectionString = 'Server=tcp:${sqlServerFqdn},1433;Initial Catalog=${sqlDatabaseName};Persist Security Info=False;User ID=${sqlAdminLogin};Password=${sqlAdminPassword};MultipleActiveResultSets=False;Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;'

resource webApp 'Microsoft.Web/sites@2022-09-01' = {
  name:     webAppName
  location: location
  kind:     'app'  // Windows web app
  properties: {
    serverFarmId:          appServicePlanId
    httpsOnly:             true
    virtualNetworkSubnetId: appSubnetId
    siteConfig: {
      netFrameworkVersion:  'v8.0'
      linuxFxVersion:       ''           // blank = Windows runtime
      windowsFxVersion:     ''
      alwaysOn:             (appServicePlanSku != 'F1')  // F1 doesn't support AlwaysOn
      http20Enabled:        true
      minTlsVersion:        '1.2'

      appSettings: [
        {
          name:  'ASPNETCORE_ENVIRONMENT'
          value: 'Production'
        }
        {
          name:  'ALLOWED_ORIGINS'
          value: 'https://${staticWebAppHostname}'
        }
        {
          name:  'WEBSITE_DNS_SERVER'
          value: '168.63.129.16'
        }
        {
          name:  'WEBSITE_VNET_ROUTE_ALL'
          value: '1'
        }
      ]

      connectionStrings: [
        {
          name:             'DefaultConnection'
          connectionString: sqlConnectionString
          type:             'SQLAzure'
        }
      ]
    }
  }
}

// =============================================================================
// OUTPUTS
// =============================================================================

@description('Resource ID of the Web App.')
output id string = webApp.id

@description('Name of the Web App.')
output name string = webApp.name

@description('Default hostname of the Web App.')
output defaultHostName string = webApp.properties.defaultHostName
