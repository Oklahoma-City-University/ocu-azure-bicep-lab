// =============================================================================
//  main.bicepparam  —  Development environment
//
//  Usage:
//    az deployment group create \
//      --resource-group my-rg \
//      --template-file main.bicep \
//      --parameters main.bicepparam
//
//  Sensitive values (sqlAdminLogin, sqlAdminPassword) should be supplied
//  via the CLI --parameters flag or environment variables rather than
//  stored in this file:
//
//    az deployment group create \
//      --resource-group my-rg \
//      --template-file main.bicep \
//      --parameters main.bicepparam \
//               sqlAdminLogin=sqladmin \
//               sqlAdminPassword=$SQL_PASSWORD
// =============================================================================

using './main.bicep'

// ── Identity & naming ────────────────────────────────────────────────────────
param appName = 'ocu-azure-lab'        // Change this — must be globally unique, lowercase

// ── Region ───────────────────────────────────────────────────────────────────
param location = 'centralus'          // Change to your nearest Azure region

// ── SQL credentials (override at deploy time — do NOT commit real values) ───
param sqlAdminLogin    = 'sqladmin'
param sqlAdminPassword = 'CHANGE_ME_AT_DEPLOY_TIME!'

// ── Network ──────────────────────────────────────────────────────────────────
// VNet is provisioned automatically. App Service uses VNet integration;
// SQL Server is accessed via private endpoint (public access disabled).

// ── Sizing (cost-optimised for dev/class) ────────────────────────────────────
param appServicePlanSku = 'B1'             // Basic tier — ~$13/month
param staticWebAppSku   = 'Free'           // Use 'Standard' to enable linkedBackends API proxy
param sqlDatabaseSku    = 'Basic'          // Basic 5 DTU — ~$5/month
