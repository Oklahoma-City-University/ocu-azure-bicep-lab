// =============================================================================
// Static Web App Module
// Provisions a Static Web App for front-end hosting
// =============================================================================

@description('Azure region for the resource.')
param location string

@description('Name of the Static Web App.')
param staticWebAppName string

@description('Static Web App pricing tier.')
param staticWebAppSku string

resource staticWebApp 'Microsoft.Web/staticSites@2022-09-01' = {
  name:     staticWebAppName
  location: location
  sku: {
    name: staticWebAppSku
    tier: staticWebAppSku
  }
  properties: {}
}

// =============================================================================
// OUTPUTS
// =============================================================================

@description('Resource ID of the Static Web App.')
output id string = staticWebApp.id

@description('Name of the Static Web App.')
output name string = staticWebApp.name

@description('Default hostname of the Static Web App.')
output defaultHostname string = staticWebApp.properties.defaultHostname
