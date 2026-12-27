# TeaLedger Backend — Local Development

## Prerequisites

- .NET SDK compatible with the API project
- PostgreSQL
- The repository's configured development environment variables

## Start the API

1. Configure the PostgreSQL connection string using the project's existing configuration.
2. Open a terminal in the backend API project directory.
3. Restore dependencies:

   `dotnet restore`

4. Apply EF Core migrations if they are not applied automatically:

   `dotnet ef database update`

5. Run the API:

   `dotnet run`

## Verify the service

- `GET /api/health` — API health
- `GET /api/health/database` — database connectivity
- `GET /api/farmer/profile` — authenticated farmer profile

The farmer profile endpoint requires a valid JWT for a user with the Farmer role.

## Run tests

From the repository root:

`dotnet test`

Use a dedicated test database or test configuration. Never run development seed operations against production.

## Production deployment

The `Backend CI` workflow builds the API on pull requests and deploys it to the
`tealedger-api` Azure Container App when changes reach `main`. Deployment uses
GitHub Actions OIDC through the `production` environment; it does not use a
publish-profile or registry password.

The environment must define `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, and
`AZURE_SUBSCRIPTION_ID`. The federated credential must match
`repo:eshanhasitha/TeaLedger:environment:production`. Its identity needs
`AcrPush` on the `tealedger` registry and `Container Apps Contributor` scoped
to the `tealedger-api` app.

Database migrations are not run automatically during deployment. Review and
apply pending migrations through an authorized database migration connection
before deploying any release that changes the EF Core model.

## Security notes

- Do not commit passwords, JWT secrets, or production connection strings.
- Do not return internal exception details to API clients.
- Use the existing password-hashing service for development accounts.
- Verify authorization for every role-protected endpoint.
