# Security baseline

Applied to every scaffold. In a single-project solution, drop the layer suffix from the namespaces.

## Security headers middleware

`Security/SecurityHeadersMiddleware.cs` in the web project:

```csharp
using System.Security.Cryptography;

namespace Acme.Portal.Web.Security;

public sealed class SecurityHeadersMiddleware(RequestDelegate next, IHostEnvironment environment)
{
    public const string NonceItemKey = "csp-nonce";

    public Task InvokeAsync(HttpContext context)
    {
        var nonce = Convert.ToBase64String(RandomNumberGenerator.GetBytes(16));
        context.Items[NonceItemKey] = nonce;

        // dotnet watch / Browser Link use a WebSocket on another port during development.
        var connectSrc = environment.IsDevelopment() ? "'self' ws: wss:" : "'self'";

        var headers = context.Response.Headers;
        headers.ContentSecurityPolicy =
            "default-src 'self'; " +
            $"script-src 'self' 'nonce-{nonce}'; " +
            "style-src 'self'; " +
            "img-src 'self' data:; " +
            $"connect-src {connectSrc}; " +
            "object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'none'";
        headers.XContentTypeOptions = "nosniff";
        headers.XFrameOptions = "DENY";
        headers["Referrer-Policy"] = "strict-origin-when-cross-origin";

        return next(context);
    }
}
```

`img-src data:` is needed by the SVG icons in Bootstrap's stylesheet.

## Program.cs

Change the generated file; keep whatever the template added for authentication and persistence.

```csharp
builder.Services.AddControllersWithViews(options =>
    options.Filters.Add(new AutoValidateAntiforgeryTokenAttribute()));
```

```csharp
if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Error");
    app.UseHsts();
}

app.UseMiddleware<SecurityHeadersMiddleware>();
app.UseHttpsRedirection();
```

The position matters. The middleware sits after the exception handler, so a re-executed error request gets the headers again, and it sets them directly instead of in `OnStarting`, so the developer exception page (which clears the response) still renders with its inline styles in Development.

## Layout

The import map is an inline script, so it needs the nonce:

```cshtml
<script type="importmap" nonce="@Context.Items[Acme.Portal.Web.Security.SecurityHeadersMiddleware.NonceItemKey]"></script>
```

The tag helper omits the element when there are no entries, so its absence from the rendered page is not an error.

## No inline CSS or JavaScript

- Views contain markup and data binding only.
- Shared styles go in `wwwroot/css/`, view-specific styles in a scoped `<View>.cshtml.css` file.
- Scripts go in `wwwroot/js/`, one file per feature or page, included through `@section Scripts`.
- Pass server values to scripts through `data-*` attributes and attach handlers with `addEventListener`.

## Error page

The template's `Error.cshtml` explains the Development environment to end users. Replace that text with a neutral message that keeps only the request ID.

## Antiforgery

- The global filter validates the token on every unsafe HTTP method. Form tag helpers emit the token automatically; `fetch` calls must send it in a header.
- .NET 11 additionally adds a header-based cross-origin check (`Sec-Fetch-Site` / `Origin`) by default. It complements the token; keep both. A legitimate cross-origin form post then needs a CORS policy that names the origin and allows credentials.
- `[IgnoreAntiforgeryToken]` disables both protections. Use it only on endpoints that don't authenticate through cookies or other credentials the browser sends automatically.

## Extending the policy

Adding a CDN, web font, analytics script, or external form target requires a specific source in the matching directive. Prefer local files under `wwwroot/lib`. Do not add `unsafe-inline` or `unsafe-eval`.
