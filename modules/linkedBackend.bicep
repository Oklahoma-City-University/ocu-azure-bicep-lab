// =============================================================================
// Linked Backend Module
// Registers an App Service as the API backend for a Static Web App
// This enables the Static Web App to proxy /api/* requests to the App Service
// =============================================================================

@description('Azure region for the resource.')
param location string

@description('Name of the parent Static Web App.')
param staticWebAppName string

@description('Resource ID of the Web App backend.')
param webAppId string

resource staticWebApp 'Microsoft.Web/staticSites@2022-09-01' existing = {
  name: staticWebAppName
}

resource linkedBackend 'Microsoft.Web/staticSites/linkedBackends@2022-09-01' = {
  parent: staticWebApp
  name:   'backend'
  properties: {
    backendResourceId: webAppId
    region:            location
  }
}

// =============================================================================
// OUTPUTS
// =============================================================================

@description('Resource ID of the linked backend.')
output id string = linkedBackend.id

@description('Name of the linked backend.')
output name string = linkedBackend.name
