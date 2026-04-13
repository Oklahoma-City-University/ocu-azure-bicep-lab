# Azure Infrastructure — Static Web App + .NET API + SQL Database

## Architecture

```
┌─────────────────────┐
│   Static Web App    │  (front-end: HTML / JS / CSS / Blazor WASM)
│  Microsoft.Web/     │
│  staticSites        │
└────────┬────────────┘
         │  /api/* proxied via linkedBackends
         ▼
┌──────────────────────────────────────────────────────────────┐
│  Virtual Network  (10.0.0.0/16)                              │
│                                                              │
│  ┌────────────────────────┐     ┌──────────────────────────┐ │
│  │ snet-app (10.0.1.0/24) │     │ snet-sql (10.0.2.0/24)  │ │
│  │                        │     │                          │ │
│  │  App Service           │     │  Private Endpoint        │ │
│  │  .NET 8 Web API        │────►│  → Azure SQL Server      │ │
│  │  (VNet integrated)     │     │  (public access disabled)│ │
│  └────────────────────────┘     └──────────────────────────┘ │
│                                                              │
│  Private DNS Zone: privatelink.database.windows.net          │
└──────────────────────────────────────────────────────────────┘
         ▲
         │ hosts
┌─────────────────────┐
│   App Service Plan  │
│   (Windows, B1+)    │
└─────────────────────┘
```

## Files

```
main.bicep              ← orchestrates all modules
main.bicepparam         ← dev-environment parameter values
modules/
  appServicePlan.bicep      ← App Service Plan resource
  sqlServer.bicep           ← SQL Server (public access disabled)
  sqlDatabase.bicep         ← SQL Database resource
  vnet.bicep                ← VNet, subnets, private endpoint, private DNS zone
  webApp.bicep              ← App Service (.NET backend, VNet integrated)
  staticWebApp.bicep        ← Static Web App (frontend)
  linkedBackend.bicep       ← Links Static Web App to App Service
deploy.yml              ← CI/CD pipeline (GitHub Actions, triggers on infra/** changes)
```

## Module Structure

The Bicep template is organized into **modular components** for better maintainability and reusability:

- **appServicePlan.bicep** — Windows-based App Service Plan
- **sqlServer.bicep** — SQL Server with public access disabled (accessed via private endpoint)
- **sqlDatabase.bicep** — SQL Database with configurable SKU
- **vnet.bicep** — Virtual Network with delegated App Service subnet, SQL private endpoint, and private DNS zone
- **webApp.bicep** — App Service with VNet integration, connection string, and app settings
- **staticWebApp.bicep** — Static Web App for front-end hosting
- **linkedBackend.bicep** — Registers the App Service as API backend

Each module exports key outputs (resource IDs, hostnames, etc.) that are consumed by `main.bicep` for orchestration.

## Deploy Manually

### Prerequisites
```bash
az bicep install
az login
az account set --subscription <YOUR_SUBSCRIPTION_ID>
```

### Create resource group
```bash
az group create --name rg-ocu-azure-lab --location centralus
```

### Deploy
```bash
az deployment group create \
  --resource-group rg-ocu-azure-lab \
  --template-file main.bicep \
  --parameters main.bicepparam \
               sqlAdminLogin=sqladmin \
               sqlAdminPassword='<STRONG_PASSWORD>'
```

Note: The `linkedBackend` module is conditionally deployed — it only runs when `staticWebAppSku` is set to `Standard`.
With `Free`, the Static Web App still deploys, but backend linking is skipped.

The deployment also outputs a `@secure()` ADO.NET connection string (`sqlConnectionString`) for reference. This value is masked in CLI output and should not be logged in CI.

### View outputs
```bash
az deployment group show \
  --resource-group rg-ocu-azure-lab \
  --name main \
  --query properties.outputs
```

## Deploy via GitHub Actions

1. Create an Azure Service Principal:
   ```bash
   az ad sp create-for-rbac \
     --name "github-actions" \
     --role contributor \
     --scopes /subscriptions/<YOUR_SUBSCRIPTION_ID> \
     --sdk-auth
   ```

2. Add **GitHub Secrets** (Settings → Secrets and variables → Actions):

   | Secret | Value |
   |---|---|
   | `AZURE_CREDENTIALS` | Full JSON from step 1 |
   | `SQL_ADMIN_LOGIN` | Your SQL admin username |
   | `SQL_ADMIN_PASSWORD` | Your SQL admin password |

3. Add a **GitHub Variable**:

   | Variable | Value |
   |---|---|
   | `APP_NAME` | Globally unique lowercase prefix, e.g. `ocu-azure-lab` |

4. Push to `main` — the workflow triggers automatically when files under `infra/` change (or via manual `workflow_dispatch`).

The pipeline validates the template before deploying (`Validate` → `Incremental` deployment mode) using the `azure/arm-deploy@v2` action.

## Reading the Connection String in .NET

The App Service stores the connection string under the name `DefaultConnection`.  
In your `Program.cs` or `Startup.cs`:

```csharp
// Entity Framework Core
builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseSqlServer(
        builder.Configuration.GetConnectionString("DefaultConnection")));
```

When running locally, add it to `appsettings.Development.json`:
```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=(localdb)\\mssqllocaldb;Database=MyAppDb;Trusted_Connection=True;"
  }
}
```

## Cleanup
```bash
az group delete --name rg-ocu-azure-lab --yes --no-wait
```

## Estimated Monthly Cost (dev sizes)

| Resource | SKU | ~Cost |
|---|---|---|
| App Service Plan | B1 Basic | ~$13 |
| App Service | (included in plan) | — |
| Azure SQL Database | Basic 5 DTU | ~$5 |
| Static Web App | Free | $0 |
| VNet / Subnets | — | $0 |
| Private Endpoint | — | ~$7.30 |
| Private DNS Zone | — | ~$0.50 |
| **Total** | | **~$26/month** |

If you set `staticWebAppSku` to `Standard` to enable backend linking, expected monthly cost will be higher.

**Note:** VNet integration requires App Service Plan at **B1 (Basic) tier or higher**. The F1 (Free) tier does not support VNet integration.
