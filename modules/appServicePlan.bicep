// =============================================================================
// App Service Plan Module
// Provisions a Windows App Service Plan for .NET applications
// =============================================================================

@description('Azure region for the resource.')
param location string

@description('Name of the App Service Plan.')
param appServicePlanName string

@description('App Service Plan SKU.')
param appServicePlanSku string

resource appServicePlan 'Microsoft.Web/serverfarms@2022-09-01' = {
  name:     appServicePlanName
  location: location
  sku: {
    name: appServicePlanSku
  }
  properties: {
    reserved: false  // false = Windows host
  }
}

// =============================================================================
// OUTPUTS
// =============================================================================

@description('Resource ID of the App Service Plan.')
output id string = appServicePlan.id

@description('Name of the App Service Plan.')
output name string = appServicePlan.name
