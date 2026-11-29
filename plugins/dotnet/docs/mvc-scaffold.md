# MVC Scaffold

Scaffolds a brand-new ASP.NET Core MVC web application from scratch using the real `dotnet` CLI, targeting .NET 10 or .NET 11, with a verified security baseline and the structure and deliverables chosen up front.

## What it is

`dotnet new mvc` produces a single project with no Content Security Policy, antiforgery applied action by action, and nothing to prove it behaves correctly. This skill asks for the decisions that change the shape of the application — target framework, solution structure, persistence, authentication, optional deliverables — checks current guidance, and only then generates the project from the official templates.

It never assumes the environment is ready: the installed SDKs are checked first, and if the chosen one is missing the skill only guides the installation. It never calls the job done at file-generation time: the solution is built, tests are run when present, and the running application is requested.

## When to use it

- Starting a new server-rendered web application with controllers and Razor views.
- Choosing between a Clean Architecture solution and a single project before any code exists.

Not the right skill for changing a project that already exists, for HTTP APIs without views (see `minimal-api-scaffold`), or for Razor Pages, Blazor, and SPA applications.

## What it asks

- **Target framework** — .NET 10 (Long Term Support) or .NET 11 (Standard Term Support); never picked silently.
- **Structure** — Clean Architecture (`Domain`, `Application`, `Infrastructure`, `Web`) or a single project.
- **Persistence and authentication** — no database or an EF Core provider; no authentication, local accounts, Microsoft Entra ID, or Windows authentication.
- **Optional deliverables** — xUnit integration tests, a multi-stage Dockerfile, liveness and readiness health checks.

## What it guarantees

- **Security baseline always applied** — global antiforgery validation, a nonce-based Content Security Policy and related headers, and a neutral error page.
- **No inline CSS or JavaScript** — views hold markup and binding only.
- **Consistent versions** — the SDK is pinned and framework packages stay on the target framework's major.
- **Verified result** — build, tests, a request to the running application, and the container image when requested; anything not validated is reported.
