# Authentication

Generate the web project with the template option that matches the answer, after checking `dotnet new mvc --help`:

| Answer | Option |
|---|---|
| ASP.NET Core Identity, local accounts | `--auth Individual` (SQLite by default, `-uld` for SQL Server LocalDB) |
| Microsoft Entra ID, single tenant | `--auth SingleOrg` |
| Microsoft Entra ID, multiple tenants | `--auth MultiOrg` |
| Windows authentication | `--auth Windows` |

Then apply the security baseline on top of the generated `Program.cs`.

## Local accounts (Identity)

**Client-side validation under the Content Security Policy.** The default Identity UI loads validation scripts from a CDN with an inline fallback, both blocked by the policy. Override the partial with local files by creating `Areas/Identity/Pages/_ValidationScriptsPartial.cshtml` (a copy under `Views/Shared` does not take precedence):

```cshtml
<script src="~/lib/jquery-validation/dist/jquery.validate.min.js"></script>
<script src="~/lib/jquery-validation-unobtrusive/dist/jquery.validate.unobtrusive.min.js"></script>
```

Request `/Identity/Account/Login` and confirm there is no CDN reference or inline script besides the import map.

**External providers** (Google, Microsoft, and similar) start with a form post that redirects off-site. Browsers can apply `form-action` to that redirect, so add the provider's origin to the directive.

**Clean Architecture.** The template puts the `DbContext` and migrations in `Web/Data`. Move them to `Infrastructure`, update namespaces, and move the EF Core provider packages with them. `Microsoft.EntityFrameworkCore.Design` stays referenced by the startup project.

**Other providers.** The template migrations are specific to its provider. When switching to PostgreSQL or another database, replace the provider package and connection string, delete the generated migrations, remove the `app.db` file and its project item, and create a new initial migration. Use a local tool manifest for `dotnet-ef` (`dotnet new tool-manifest`, then `dotnet tool install dotnet-ef --version "<major>.*"`) rather than a global install. Create the migration, but do not apply it unless the user asks.

## Microsoft Entra ID

- The template writes placeholder `AzureAd` values. Leave them as placeholders and list what the user must fill in. A client secret goes in user secrets or a vault, never in `appsettings*.json`.
- The template requires authentication on every controller. Mark the `Error` action `[AllowAnonymous]` so failures don't turn into sign-in redirects.
- If you replace the controller filter with a fallback authorization policy, allow anonymous access explicitly on static assets and health check endpoints.
- If sign-in or sign-out is triggered by a form post, add the identity provider origin to `form-action`.
- The application can't be validated end to end without a real app registration. Say so in the report.

## Windows authentication

It relies on credentials the browser attaches automatically, so antiforgery protection remains necessary. Hosting requirements (IIS, or Negotiate on Kestrel) affect the Dockerfile option: confirm the target host before combining the two.
