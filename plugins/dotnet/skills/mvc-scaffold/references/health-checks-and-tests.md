# Health checks and tests

## Health checks

Register in `Program.cs`:

```csharp
builder.Services.AddHealthChecks();
```

Map after `MapStaticAssets`:

```csharp
app.MapHealthChecks("/health/live", new() { Predicate = _ => false }).AllowAnonymous();
app.MapHealthChecks("/health/ready", new() { Predicate = check => check.Tags.Contains("ready") }).AllowAnonymous();
```

Liveness runs no dependency checks, so an external outage doesn't cause restarts. Readiness runs the checks tagged `ready`. With a database, add `Microsoft.Extensions.Diagnostics.HealthChecks.EntityFrameworkCore` (same major as the target framework) and register next to the `DbContext`:

```csharp
services.AddHealthChecks().AddDbContextCheck<AppDbContext>(tags: ["ready"]);
```

The endpoints return only a status word. Don't add detailed output to anonymous endpoints.

## Test project

```bash
dotnet new xunit -n Acme.Portal.Web.Tests -o tests/Acme.Portal.Web.Tests -f net10.0
dotnet sln add tests/Acme.Portal.Web.Tests
dotnet add tests/Acme.Portal.Web.Tests reference src/Acme.Portal.Web
dotnet add tests/Acme.Portal.Web.Tests package Microsoft.AspNetCore.Mvc.Testing --version "10.*"
```

Delete the placeholder `UnitTest1.cs`; an empty test proves nothing. Current templates make the implicit `Program` class visible to tests. If the build reports it as inaccessible, add `public partial class Program { }` at the end of `Program.cs`.

`ApplicationSmokeTests.cs` — remove the health test if health checks weren't chosen:

```csharp
using System.Net;
using System.Text.RegularExpressions;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;

namespace Acme.Portal.Web.Tests;

// Exists only in the test assembly, to exercise the application's global behavior.
public class ProbeController : Controller
{
    [HttpPost("/probe")]
    public IActionResult Post([FromForm] string? value) => Content("accepted");

    [HttpGet("/probe/throw")]
    public IActionResult Throw() => throw new InvalidOperationException("probe");
}

public class ApplicationSmokeTests(WebApplicationFactory<Program> factory)
    : IClassFixture<WebApplicationFactory<Program>>
{
    private HttpClient Client() => factory
        .WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Production");
            builder.ConfigureTestServices(services => services.AddControllersWithViews()
                .AddApplicationPart(typeof(ProbeController).Assembly));
        })
        .CreateClient(new() { BaseAddress = new Uri("https://localhost"), AllowAutoRedirect = false });

    [Fact]
    public async Task Home_page_sends_security_headers_and_inline_scripts_carry_the_nonce()
    {
        var response = await Client().GetAsync("/");
        response.EnsureSuccessStatusCode();

        var csp = response.Headers.GetValues("Content-Security-Policy").Single();
        var nonce = Regex.Match(csp, "'nonce-([^']+)'").Groups[1].Value;
        var html = WebUtility.HtmlDecode(await response.Content.ReadAsStringAsync());
        var inlineScripts = Regex.Matches(html, "<script[^>]*>")
            .Select(match => match.Value)
            .Where(tag => !tag.Contains(" src="));

        Assert.NotEmpty(nonce);
        Assert.All(inlineScripts, tag => Assert.Contains($"nonce=\"{nonce}\"", tag));
        Assert.Equal("nosniff", response.Headers.GetValues("X-Content-Type-Options").Single());
    }

    [Fact]
    public async Task Post_without_antiforgery_token_is_rejected()
    {
        var response = await Client().PostAsync("/probe", new FormUrlEncodedContent([new("value", "x")]));

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task Error_page_keeps_security_headers()
    {
        var response = await Client().GetAsync("/probe/throw");

        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        Assert.True(response.Headers.Contains("Content-Security-Policy"));
    }

    [Fact]
    public async Task Static_asset_is_served()
    {
        var response = await Client().GetAsync("/css/site.css");

        response.EnsureSuccessStatusCode();
    }

    [Theory]
    [InlineData("/health/live")]
    [InlineData("/health/ready")]
    public async Task Health_endpoint_reports_healthy(string path)
    {
        var response = await Client().GetAsync(path);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }
}
```

## Adapting the tests

- **Authentication:** when the home page requires sign-in, assert the redirect or challenge instead of success, and add a test authentication handler only if the user wants authenticated scenarios.
- **SQLite:** readiness returns 503 while the database file doesn't exist. Give the tests their own database inside `WithWebHostBuilder`:

  ```csharp
  var database = Path.Combine(Path.GetTempPath(), $"portal-tests-{Guid.NewGuid():N}.db");
  File.WriteAllBytes(database, []);
  builder.UseSetting("ConnectionStrings:DefaultConnection", $"Data Source={database}");
  ```

- **Server databases:** tests must not depend on a running server. Test liveness only, and report that readiness against the real provider was not tested. Don't silently swap the provider; offer Testcontainers if the user wants that coverage.
