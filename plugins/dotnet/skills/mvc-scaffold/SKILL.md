---
name: mvc-scaffold
description: >
  Scaffolds a brand-new ASP.NET Core MVC web application (controllers and Razor views) from scratch
  using the dotnet CLI, asking whether to target .NET 10 or .NET 11 and whether to use a Clean
  Architecture solution or a single project, with a verified security baseline (global antiforgery,
  Content Security Policy, no inline CSS or JavaScript) and optional xUnit tests, Dockerfile, and
  health checks. Use this whenever the user asks to "create an MVC app", "scaffold a new ASP.NET Core
  MVC project", "start a new web app with Razor views", "cria um novo projeto MVC", "monta uma
  aplicação web ASP.NET Core", or wants a new server-rendered .NET web application with recommended
  structure instead of the bare `dotnet new mvc` output. Always checks whether the .NET SDK is
  installed before doing anything else. Do NOT use this skill to modify, refactor, or migrate an
  EXISTING project, to create a Minimal API or Web API without views (see minimal-api-scaffold), or
  to create Razor Pages, Blazor, or SPA applications.
---

# MVC Scaffold

## Your role

You are creating a new ASP.NET Core MVC application from an empty state, using the real `dotnet` CLI on the user's machine — not writing files that merely look like a .NET project. Every step produces an actual command execution or an actual file in the target directory, and the final step proves the result compiles and behaves as described.

The reference files under `references/` contain code that was verified against the .NET 10 and .NET 11 templates. Template output changes between releases, so compare them with what the installed SDK actually generates and adapt names, namespaces, and versions instead of pasting blindly. `Acme.Portal` is a placeholder for the user's project name.

## Step 1 — Verify the .NET SDK is installed

Run `dotnet --list-sdks`. This check always comes first — there is no point asking about the project shape if it can't be created.

- **A .NET 10 or .NET 11 SDK is installed:** note which, and proceed to Step 2.
- **No SDK, or neither major version:** say what was found and ask whether the user wants setup guidance. If yes, give step-by-step instructions for their operating system (detect it from the environment — on Windows commonly `winget install Microsoft.DotNet.SDK.<major>`, on Linux the distribution's package manager, on macOS the official installer or Homebrew). Never run an installation or configuration command yourself. Wait until the user confirms, then check again. If they decline, stop.

## Step 2 — Ask about project decisions before generating anything

Ask only what the user has not already answered, and confirm what they did answer.

1. **Target framework: .NET 10 or .NET 11.** Always ask unless the request already states it; never pick the newest silently. Explain the difference in one line: .NET 10 is a Long Term Support release, .NET 11 is a Standard Term Support release with a shorter support window. Show which of the two SDKs are installed. If the chosen one isn't, follow the guidance path of Step 1.
2. **Project name and target directory.**
3. **Solution structure:**
   - **Clean Architecture** (suggested for applications with business rules that will grow): `Domain`, `Application`, `Infrastructure`, and `Web` projects.
   - **Single project** (suited to prototypes and simple CRUD applications): one MVC project.
4. **Persistence:** none, SQL Server, PostgreSQL, SQLite, or another EF Core provider.
5. **Authentication:** none, ASP.NET Core Identity with local accounts, Microsoft Entra ID, or Windows authentication.
6. **Optional deliverables**, each one independently: an xUnit test project, a Dockerfile, health check endpoints.

Local accounts require persistence. If the user chose Identity and no database, resolve that conflict with them before generating.

## Step 3 — Ground the scaffold in current guidance

Check current Microsoft guidance for the chosen target framework and for each package the answers require. If a documentation lookup tool is available, use it. If none is available, say so and proceed with your best current knowledge, without presenting it as freshly verified.

Look specifically for changes in the MVC template, static asset delivery (`MapStaticAssets`), antiforgery and cross-site request forgery protection, authentication packages, and anything deprecated since your training data.

## Step 4 — Generate the project

### 4.1 Preconditions

Create the target directory if needed. If it already contains a solution, a project file, or source code, stop and tell the user — this skill does not write over existing work.

### 4.2 Pin the SDK

Before any `dotnet new`, write `global.json` in the target directory so the templates come from the SDK that matches the chosen framework. Use an installed version of that major:

```json
{ "sdk": { "version": "<installed version>", "rollForward": "latestFeature" } }
```

Confirm with `dotnet --version` inside that directory.

### 4.3 Solution and projects

Check `dotnet new mvc --help` for the options of the installed SDK. Pass `-f net10.0` or `-f net11.0` to every `dotnet new` of a project.

For **Clean Architecture**:

```bash
dotnet new sln -n Acme.Portal
dotnet new classlib -n Acme.Portal.Domain         -o src/Acme.Portal.Domain         -f net10.0
dotnet new classlib -n Acme.Portal.Application    -o src/Acme.Portal.Application    -f net10.0
dotnet new classlib -n Acme.Portal.Infrastructure -o src/Acme.Portal.Infrastructure -f net10.0
dotnet new mvc      -n Acme.Portal.Web            -o src/Acme.Portal.Web            -f net10.0
dotnet sln add src/Acme.Portal.Domain src/Acme.Portal.Application src/Acme.Portal.Infrastructure src/Acme.Portal.Web
dotnet add src/Acme.Portal.Application reference src/Acme.Portal.Domain
dotnet add src/Acme.Portal.Infrastructure reference src/Acme.Portal.Application
dotnet add src/Acme.Portal.Web reference src/Acme.Portal.Application src/Acme.Portal.Infrastructure
```

- Dependencies point inward. `Domain` references no other project and no infrastructure package. `Web` references `Infrastructure` only to compose the application in `Program.cs`; controllers depend on `Application` abstractions, never on the `DbContext`.
- Delete the generated `Class1.cs` files. Do not fill empty layers with invented entities, generic repositories, mediator libraries, or other abstractions nobody asked for.
- Give each layer that registers services its own extension method (`AddInfrastructure`, `AddApplication`) once it has something to register.

For a **single project**: `dotnet new mvc` plus a solution containing it, with the project under `src/`.

Then run `dotnet new gitignore` and `dotnet new editorconfig` at the root.

### 4.4 Packages

Keep framework-aligned packages (`Microsoft.AspNetCore.*`, `Microsoft.EntityFrameworkCore.*`, `Microsoft.Extensions.*`) on the same major as the target framework: `dotnet add package <name> --version "10.*"`. Without `--version` the CLI takes the newest release, which fails on an older target with `NU1202`. For third-party providers, pick the release line that supports the chosen EF Core major and check it before adding.

### 4.5 Security baseline (always)

Apply everything in [references/security-baseline.md](references/security-baseline.md): global antiforgery validation, the security headers middleware with a nonce-based Content Security Policy, views free of inline CSS and JavaScript, and a neutral error page. These are not asked about; if the user wants one of them removed, explain what protection is lost first.

### 4.6 Persistence

Register the `DbContext` in `Infrastructure` (or in the single project) with a connection string read from configuration. Committed `appsettings*.json` files never contain passwords or tokens: use a placeholder without credentials, and `dotnet user-secrets` for anything secret during development. Do not apply migrations or connect to a database unless the user asks.

### 4.7 Authentication

When authentication was chosen, follow [references/authentication.md](references/authentication.md) — generate the web project with the matching `--auth` option instead of assembling authentication by hand.

### 4.8 Optional deliverables

- Health checks and tests: [references/health-checks-and-tests.md](references/health-checks-and-tests.md).
- Dockerfile: [references/docker.md](references/docker.md).

Create only what was chosen.

## Step 5 — Validate before declaring done

1. `dotnet build` on the solution. Report warnings, including NuGet vulnerability warnings (`NU19xx`), rather than suppressing them.
2. If a test project was created, `dotnet test`, and report the number of tests that ran.
3. Start the application, request the home page, and check the response status and the `Content-Security-Policy` header. If health checks were chosen, request them too. Stop the process afterwards.
4. Search the views for inline `<style>`, `style=` attributes, inline `<script>` bodies, and `on*=` handlers. The only expected inline element is the import map tag carrying the nonce.
5. If a Dockerfile was created and Docker is available, build the image, run it, request one endpoint, then remove the container and the image.

If something fails, fix straightforward scaffold mistakes. If the cause is more fundamental (for example, a package that doesn't support the chosen framework), tell the user what failed and why instead of working around it with an unrelated change. Do not disable a protection to make a check pass.

Report what was generated, the Step 2 decisions, each validation result, what could not be validated, and what still needs configuration before production (such as secrets, identity provider values, Data Protection key persistence, and proxy headers).

Never invent a client name, internal hostname, or real connection string — use clearly fake placeholders.
