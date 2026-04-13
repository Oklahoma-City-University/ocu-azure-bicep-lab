## Plan: VNet + Managed Identity SQL

Move this infrastructure to private app-to-database connectivity by adding VNet integration for App Service, Private Endpoint + Private DNS for Azure SQL, and managed identity-only database authentication. Keep Static Web App on Standard so linked backend remains enabled.

### Steps
1. Phase 1 - Network foundation: Add a new networking module set to create one VNet with two subnets: one delegated subnet for App Service VNet integration and one subnet for SQL Private Endpoint. Include configurable CIDR params in main template.
2. Phase 2 - SQL private networking: Add SQL Private Endpoint resources and Private DNS zone/link resources so SQL resolves privately from the VNet. Disable public SQL access in SQL server module.
3. Phase 3 - App Service identity + VNet integration: Update Web App module to enable system-assigned managed identity and bind virtualNetworkSubnetId to the delegated subnet. Replace SQL password connection string with managed identity auth string.
4. Phase 4 - Entra admin + DB access bootstrap: Add SQL Entra admin configuration and output web app principal ID for DB user provisioning. Use a post-deploy command/script to create DB user from external provider and grant db_datareader/db_datawriter.
5. Phase 5 - Main orchestration wiring: Update main orchestration to pass subnet IDs, SQL identifiers, and identity outputs across modules. Keep linked backend enabled by setting staticWebAppSku to Standard.
6. Phase 6 - Parameter model updates: Remove app runtime dependency on sqlAdminPassword for connection strings. Add network params for address spaces/subnets with safe defaults.
7. Phase 7 - Documentation + operations: Update README/TUTORIAL with Standard tier requirement, private networking behavior, and post-deploy DB user creation commands.

### Relevant files
- /Users/jeffmaxwell/Desktop/arm2/main.bicep
- /Users/jeffmaxwell/Desktop/arm2/modules/webApp.bicep
- /Users/jeffmaxwell/Desktop/arm2/modules/sqlServer.bicep
- /Users/jeffmaxwell/Desktop/arm2/modules/sqlDatabase.bicep
- /Users/jeffmaxwell/Desktop/arm2/modules/staticWebApp.bicep
- /Users/jeffmaxwell/Desktop/arm2/modules/linkedBackend.bicep
- /Users/jeffmaxwell/Desktop/arm2/main.bicepparam
- /Users/jeffmaxwell/Desktop/arm2/README.md
- /Users/jeffmaxwell/Desktop/arm2/TUTORIAL.md

### Verification
1. Compile and lint: az bicep build on main template and verify no diagnostics.
2. What-if in target RG: confirm SQL public access disabled, private endpoint resources created, and linked backend still deploys with Standard tier.
3. Runtime config validation: verify Web App has system-assigned identity and VNet integration subnet assignment.
4. DNS validation: verify SQL private DNS resolution path.
5. Data-plane auth validation: run DB user creation script and validate app connectivity using managed identity without SQL password in app settings.

### Decisions
- SQL access model: managed identity only for app-to-database authentication.
- Static Web App tier: Standard.
- VNet scope: App Service VNet integration + SQL private endpoint only.
- Included scope: network isolation, private SQL, managed identity auth path, documentation updates.
- Excluded scope: private endpoint for App Service ingress and advanced edge patterns.

### Further considerations
1. SQL Entra admin principal choice: dedicated Entra group vs single user.
2. Cost impact: Standard SWA + private endpoint/DNS increases monthly cost.
3. CI/CD secret hygiene: remove app SQL password usage from pipeline once MI path is validated.
