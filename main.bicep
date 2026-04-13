// =============================================================================
//  main.bicep
//  Provisions:
//    - Azure Static Web App (front-end)
//    - App Service Plan + App Service running .NET 8   (back-end API)
//    - Azure SQL Server + Database                      (data layer)
//    - Linked Backend connecting Static Web App → API
//
//  Deploy:
//    az deployment group create \
//      --resource-group <rg-name> \
//      --template-file main.bicep \
//      --parameters main.bicepparam
// =============================================================================

// ---------------------------------------------------------------------------
// PARAMETERS
// ---------------------------------------------------------------------------

@description('Azure region for all resources. Defaults to the resource group location.')
param location string = resourceGroup().location

@description('Short globally-unique lowercase prefix used to name every resource.')
@minLength(3)
@maxLength(16)
param appName string

@description('SQL Server administrator login name.')
param sqlAdminLogin string

@description('SQL Server administrator password. Must meet Azure complexity requirements.')
@secure()
param sqlAdminPassword string

@description('App Service Plan SKU.')
@allowed(['B1', 'B2', 'B3', 'S1', 'S2', 'S3'])
param appServicePlanSku string = 'B1'

@description('Static Web App pricing tier.')
@allowed(['Free', 'Standard'])
param staticWebAppSku string = 'Free'

@description('Azure SQL Database SKU name.')
@allowed(['Basic', 'S0', 'S1', 'S2', 'GP_S_Gen5_1', 'GP_S_Gen5_2'])
param sqlDatabaseSku string = 'Basic'

// ---------------------------------------------------------------------------
// VARIABLES
// ---------------------------------------------------------------------------

var appServicePlanName  = 'asp-${appName}'
var webAppName          = 'wa-api-${appName}'
var staticWebAppName    = 'swa-${appName}'
var sqlServerName       = 'sql-${appName}'
var sqlDatabaseName     = 'db-${appName}'

// Build the ADO.NET connection string from resource properties so Bicep
// can detect the implicit dependency (SQL Server → App Service ordering).
var sqlConnectionString = 'Server=tcp:${sqlServerModule.outputs.fullyQualifiedDomainName},1433;Initial Catalog=${sqlDatabaseName};Persist Security Info=False;User ID=${sqlAdminLogin};Password=${sqlAdminPassword};MultipleActiveResultSets=False;Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;'

// ---------------------------------------------------------------------------
// MODULE: App Service Plan
// ---------------------------------------------------------------------------

module appServicePlanModule 'modules/appServicePlan.bicep' = {
  name: 'appServicePlan-deployment'
  params: {
    location:            location
    appServicePlanName:  appServicePlanName
    appServicePlanSku:   appServicePlanSku
  }
}

// ---------------------------------------------------------------------------
// MODULE: SQL Server
// ---------------------------------------------------------------------------

module sqlServerModule 'modules/sqlServer.bicep' = {
  name: 'sqlServer-deployment'
  params: {
    location:         location
    sqlServerName:    sqlServerName
    sqlAdminLogin:    sqlAdminLogin
    sqlAdminPassword: sqlAdminPassword
  }
}

// ---------------------------------------------------------------------------
// MODULE: Virtual Network + Private Endpoint
// ---------------------------------------------------------------------------

module vnetModule 'modules/vnet.bicep' = {
  name: 'vnet-deployment'
  params: {
    location:    location
    appName:     appName
    sqlServerId: sqlServerModule.outputs.id
  }
}

// ---------------------------------------------------------------------------
// MODULE: SQL Database
// ---------------------------------------------------------------------------

module sqlDatabaseModule 'modules/sqlDatabase.bicep' = {
  name: 'sqlDatabase-deployment'
  params: {
    location:        location
    sqlDatabaseName: sqlDatabaseName
    sqlDatabaseSku:  sqlDatabaseSku
    sqlServerName:   sqlServerModule.outputs.name
  }
}

// ---------------------------------------------------------------------------
// MODULE: Web App
// ---------------------------------------------------------------------------

module webAppModule 'modules/webApp.bicep' = {
  name: 'webApp-deployment'
  params: {
    location:               location
    webAppName:             webAppName
    appServicePlanId:       appServicePlanModule.outputs.id
    appServicePlanSku:      appServicePlanSku
    staticWebAppHostname:   staticWebAppModule.outputs.defaultHostname
    sqlServerFqdn:          sqlServerModule.outputs.fullyQualifiedDomainName
    sqlDatabaseName:        sqlDatabaseName
    sqlAdminLogin:          sqlAdminLogin
    sqlAdminPassword:       sqlAdminPassword
    appSubnetId:            vnetModule.outputs.appSubnetId
  }
}

// ---------------------------------------------------------------------------
// MODULE: Static Web App
// ---------------------------------------------------------------------------

module staticWebAppModule 'modules/staticWebApp.bicep' = {
  name: 'staticWebApp-deployment'
  params: {
    location:        location
    staticWebAppName: staticWebAppName
    staticWebAppSku: staticWebAppSku
  }
}

// ---------------------------------------------------------------------------
// MODULE: Linked Backend
// ---------------------------------------------------------------------------

module linkedBackendModule 'modules/linkedBackend.bicep' = if (staticWebAppSku == 'Standard') {
  name: 'linkedBackend-deployment'
  params: {
    location:           location
    staticWebAppName:   staticWebAppModule.outputs.name
    webAppId:           webAppModule.outputs.id
  }
}

// ---------------------------------------------------------------------------
// OUTPUTS
// ---------------------------------------------------------------------------

@description('URL of the Static Web App (front-end).')
output staticWebAppUrl string = 'https://${staticWebAppModule.outputs.defaultHostname}'

@description('URL of the App Service (back-end API).')
output webAppUrl string = 'https://${webAppModule.outputs.defaultHostName}'

@description('Fully-qualified domain name of the Azure SQL Server.')
output sqlServerFqdn string = sqlServerModule.outputs.fullyQualifiedDomainName

@description('Name of the SQL Database.')
output sqlDatabaseName string = sqlDatabaseModule.outputs.name

@description('Name of the Virtual Network.')
output vnetName string = vnetModule.outputs.vnetName

@description('ADO.NET connection string (for reference — do not log in CI).')
@secure()
output sqlConnectionString string = sqlConnectionString
