using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Http.Features;
using Microsoft.EntityFrameworkCore;
using RmfRequests.Data;
using RmfRequests.Services;

var builder = WebApplication.CreateBuilder(args);
var dataDir = Path.GetFullPath(builder.Configuration["DataDir"] ?? "data", builder.Environment.ContentRootPath);

// Розмір скріншотів і запиту навмисно не обмежений. Великі частини multipart ASP.NET Core
// буферизує на диск (ASPNETCORE_TEMP), а не в пам'яті.
builder.WebHost.ConfigureKestrel(k =>
{
    k.Limits.MaxRequestBodySize = null;
    k.Limits.MinRequestBodyDataRate = null;
});
builder.Services.Configure<FormOptions>(o => o.MultipartBodyLengthLimit = long.MaxValue);

builder.Services.AddDbContext<AppDb>(o => o.UseNpgsql(builder.Configuration.GetConnectionString("Db")));
builder.Services.AddRazorPages();
builder.Services.AddDataProtection()
    .SetApplicationName("RmfRequests")
    .PersistKeysToFileSystem(new DirectoryInfo(Path.Combine(dataDir, "keys")));
builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme).AddCookie(o =>
{
    o.Cookie.Name = "rmf_admin";
    o.Cookie.HttpOnly = true;
    o.Cookie.SameSite = SameSiteMode.Strict;
    o.LoginPath = "/admin";
    o.ExpireTimeSpan = TimeSpan.FromDays(14);
    o.Events.OnValidatePrincipal = AdminAuth.Validate;
});
builder.Services.AddAuthorization();
builder.Services.AddSingleton(TimeProvider.System);
builder.Services.AddSingleton(Gateways.FromSystem());
builder.Services.AddSingleton<ClientKeys>();
builder.Services.AddSingleton(new Uploads(Path.Combine(dataDir, "uploads")));
builder.Services.AddSingleton<Submissions>();
builder.Services.AddScoped<AdminAuth>();
builder.Services.AddHttpClient(AddonPackage.Client, c =>
{
    c.Timeout = TimeSpan.FromSeconds(20);
    c.DefaultRequestHeaders.UserAgent.ParseAdd("rmf-requests");
});
builder.Services.AddSingleton(services => new AddonPackage(
    services.GetRequiredService<IHttpClientFactory>(), services.GetRequiredService<TimeProvider>(),
    services.GetRequiredService<ILogger<AddonPackage>>(), Path.Combine(dataDir, "addon"),
    builder.Configuration["Addon:Repository"] ?? "savant48/wagd", builder.Configuration["Addon:Branch"] ?? "master"));

var app = builder.Build();

using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<AppDb>();
    if (db.Database.IsNpgsql()) db.Database.Migrate();
    else db.Database.EnsureCreated(); // тести на SQLite
}

app.Use((context, next) =>
{
    var headers = context.Response.Headers;
    headers.XContentTypeOptions = "nosniff";
    headers.XFrameOptions = "DENY";
    headers.ContentSecurityPolicy = "default-src 'self'; img-src 'self' blob:; frame-ancestors 'none'";
    headers["Referrer-Policy"] = "same-origin";
    return next(context);
});
app.UseStaticFiles();
app.UseRouting();
app.UseAuthentication();
app.UseAuthorization();
app.MapRazorPages();

app.MapGet("/admin/files/{id:int}", async (int id, AppDb db, Uploads uploads, HttpContext http) =>
{
    var file = await db.Screenshots.FindAsync(id);
    if (file is null || !File.Exists(uploads.PathOf(file.StoredName))) return Results.NotFound();
    http.Response.Headers.CacheControl = "private, no-store";
    return Results.File(uploads.PathOf(file.StoredName), file.ContentType);
}).RequireAuthorization();

app.MapGet("/addon.zip", async (AddonPackage package, HttpContext http) =>
{
    if (await package.Get() is not { } archive)
        return Results.Text(Text.For(http.Request).DownloadFailed, "text/plain; charset=utf-8", statusCode: 503);
    http.Response.Headers.CacheControl = "no-cache";
    return Results.File(archive.Path, "application/zip", archive.FileName);
});

app.MapGet("/health", async (AppDb db) =>
    await db.Database.CanConnectAsync() ? Results.Text("ok") : Results.StatusCode(503));

app.Run();

public partial class Program;
