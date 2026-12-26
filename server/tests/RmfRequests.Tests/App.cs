using System.Net;
using System.Net.Http.Headers;
using System.Text.Json;
using System.Text.RegularExpressions;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using RmfRequests.Data;
using RmfRequests.Services;

namespace RmfRequests.Tests;

public class FakeTime : TimeProvider
{
    private DateTimeOffset _now = new(2026, 12, 25, 12, 0, 0, TimeSpan.Zero);
    public override DateTimeOffset GetUtcNow() => _now;
    public void Advance(TimeSpan by) => _now += by;
}

/// <summary>Підставляє IP клієнта з заголовка X-Test-Ip: TestServer власного не має.</summary>
public class RemoteIp : IStartupFilter
{
    public Action<IApplicationBuilder> Configure(Action<IApplicationBuilder> next) => app =>
    {
        app.Use((context, rest) =>
        {
            if (IPAddress.TryParse(context.Request.Headers["X-Test-Ip"], out var ip)) context.Connection.RemoteIpAddress = ip;
            return rest(context);
        });
        next(app);
    };
}

/// <summary>Окрема база та тека даних на кожен тест. RMF_TEST_DB вмикає PostgreSQL замість SQLite.</summary>
public sealed class App : WebApplicationFactory<Program>
{
    public const string Gateway = "172.30.0.1";
    public FakeTime Time { get; } = new();
    public FakeGitHub GitHub { get; } = new();
    public string DataDir { get; } = Directory.CreateTempSubdirectory("rmf-test-").FullName;
    public string UploadDir => Path.Combine(DataDir, "uploads");

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        builder.UseSetting("DataDir", DataDir);
        var postgres = Environment.GetEnvironmentVariable("RMF_TEST_DB");
        var database = "rmftest_" + Guid.NewGuid().ToString("N");
        builder.ConfigureTestServices(services =>
        {
            services.RemoveAll<DbContextOptions<AppDb>>();
            services.RemoveAll<IDbContextOptionsConfiguration<AppDb>>();
            services.AddDbContext<AppDb>(o =>
            {
                if (postgres is null) o.UseSqlite($"Data Source={Path.Combine(DataDir, "test.db")};Pooling=False");
                else o.UseNpgsql($"{postgres};Database={database};Pooling=false");
            });
            services.RemoveAll<TimeProvider>();
            services.AddSingleton<TimeProvider>(Time);
            services.RemoveAll<Gateways>();
            services.AddSingleton(new Gateways([IPAddress.Parse(Gateway)]));
            services.AddSingleton<IStartupFilter, RemoteIp>();
            // Жоден тест не ходить на справжній GitHub.
            services.AddHttpClient(AddonPackage.Client).ConfigurePrimaryHttpMessageHandler(() => GitHub);
        });
    }

    public HttpClient Browser(string? ip = null)
    {
        var client = CreateClient(new WebApplicationFactoryClientOptions { AllowAutoRedirect = false });
        if (ip is not null) client.DefaultRequestHeaders.Add("X-Test-Ip", ip);
        return client;
    }

    public T Db<T>(Func<AppDb, T> query)
    {
        using var scope = Services.CreateScope();
        return query(scope.ServiceProvider.GetRequiredService<AppDb>());
    }

    private bool _cleaned;

    protected override void Dispose(bool disposing)
    {
        // base.Dispose викликає цей метод удруге, вже без сервісів.
        if (!disposing || _cleaned)
        {
            base.Dispose(disposing);
            return;
        }
        _cleaned = true;
        if (Environment.GetEnvironmentVariable("RMF_TEST_DB") is not null) Db(db => db.Database.EnsureDeleted());
        base.Dispose(disposing);
        Directory.Delete(DataDir, recursive: true);
    }
}

public static class BrowserExtensions
{
    public static readonly byte[] Png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3, 4];
    public static readonly byte[] Jpeg = [0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4];
    public static readonly byte[] WebP = [.. "RIFF"u8, 4, 0, 0, 0, .. "WEBPVP8 "u8];

    public static async Task<string> Token(this HttpClient client, string page)
    {
        var html = await client.GetStringAsync(page);
        return Regex.Match(html, "name=\"__RequestVerificationToken\" type=\"hidden\" value=\"([^\"]+)\"").Groups[1].Value;
    }

    public static async Task<HttpResponseMessage> Submit(this HttpClient client, string title = "Cooldown tracker",
        string description = "Show raid cooldowns next to the roster.", IEnumerable<(string Name, HttpContent Content)>? files = null,
        bool json = false, string lang = "en")
    {
        var form = new MultipartFormDataContent
        {
            { new StringContent(await client.Token("/")), "__RequestVerificationToken" },
            { new StringContent(title), "Title" },
            { new StringContent(description), "Description" },
        };
        foreach (var (name, content) in files ?? []) form.Add(content, "Files", name);
        var request = new HttpRequestMessage(HttpMethod.Post, "/?lang=" + lang) { Content = form };
        if (json) request.Headers.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));
        return await client.SendAsync(request);
    }

    public static (string, HttpContent) File(string name, byte[] bytes, string type = "image/png")
    {
        var content = new ByteArrayContent(bytes);
        content.Headers.ContentType = new MediaTypeHeaderValue(type);
        return (name, content);
    }

    public static async Task<HttpResponseMessage> Post(this HttpClient client, string page, string action,
        params (string Key, string Value)[] fields)
    {
        var values = fields.ToDictionary(f => f.Key, f => f.Value);
        values["__RequestVerificationToken"] = await client.Token(page);
        return await client.PostAsync(action, new FormUrlEncodedContent(values));
    }

    public static Task<HttpResponseMessage> SetPassword(this HttpClient client, string password = "correct horse") =>
        client.Post("/admin", "/admin?handler=Setup", ("password", password), ("repeat", password));

    public static async Task<Dictionary<string, string>> Errors(this HttpResponseMessage response)
    {
        using var json = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return json.RootElement.GetProperty("errors").EnumerateObject().ToDictionary(p => p.Name, p => p.Value.GetString()!);
    }
}
