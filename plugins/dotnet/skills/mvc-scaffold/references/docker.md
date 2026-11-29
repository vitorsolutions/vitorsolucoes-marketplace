# Dockerfile

Write both files at the solution root. The image tags must match the target framework (`10.0` or `11.0`).

`Dockerfile` (Clean Architecture layout; for a single project keep one `.csproj` line):

```dockerfile
# syntax=docker/dockerfile:1
ARG DOTNET_VERSION=10.0

FROM mcr.microsoft.com/dotnet/sdk:${DOTNET_VERSION} AS build
WORKDIR /source
COPY global.json ./
COPY src/Acme.Portal.Domain/Acme.Portal.Domain.csproj src/Acme.Portal.Domain/
COPY src/Acme.Portal.Application/Acme.Portal.Application.csproj src/Acme.Portal.Application/
COPY src/Acme.Portal.Infrastructure/Acme.Portal.Infrastructure.csproj src/Acme.Portal.Infrastructure/
COPY src/Acme.Portal.Web/Acme.Portal.Web.csproj src/Acme.Portal.Web/
RUN dotnet restore src/Acme.Portal.Web/Acme.Portal.Web.csproj
COPY src/ src/
RUN dotnet publish src/Acme.Portal.Web/Acme.Portal.Web.csproj -c Release -o /app --no-restore /p:UseAppHost=false

FROM mcr.microsoft.com/dotnet/aspnet:${DOTNET_VERSION} AS final
WORKDIR /app
COPY --from=build /app ./
USER $APP_UID
EXPOSE 8080
ENTRYPOINT ["dotnet", "Acme.Portal.Web.dll"]
```

If the solution has `Directory.Build.props`, `Directory.Packages.props`, `nuget.config`, or `.editorconfig` rules that affect the build, copy them before the restore. The SDK image must satisfy the version in `global.json`.

`.dockerignore`:

```gitignore
**/bin/
**/obj/
**/.git
**/.vs/
**/.vscode/
**/.idea/
**/*.user
**/*.db
**/*.db-shm
**/*.db-wal
**/.env
**/.env.*
**/appsettings.Development.json
**/Dockerfile*
**/.dockerignore
tests/
```

## What to tell the user

These depend on the deployment topology, so report them instead of guessing a configuration:

- **Data Protection keys** are stored inside the container by default. Antiforgery tokens and authentication cookies stop working after a restart or across replicas until the keys are persisted to shared, protected storage.
- **TLS** usually terminates at a proxy. The "Failed to determine the https port for redirect" warning is expected then; configure forwarded headers with the known proxy addresses, never trusting every source.
- **Secrets** arrive through environment variables or a secret store at run time, never through the image.
- The runtime image has no `curl`; let the orchestrator probe the health endpoints.
