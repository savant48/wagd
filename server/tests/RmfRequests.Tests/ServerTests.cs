using System.Net;
using static RmfRequests.Tests.BrowserExtensions;

namespace RmfRequests.Tests;

public sealed class ServerTests : IDisposable
{
    private readonly App _app = new();

    public void Dispose() => _app.Dispose();

    private int Count() => _app.Db(db => db.Requests.Count());
    private string[] Stored() => Directory.Exists(_app.UploadDir) ? Directory.GetFiles(_app.UploadDir) : [];

    [Fact]
    public async Task Accepts_request_with_screenshots_and_redirects_to_thanks()
    {
        var client = _app.Browser();
        var response = await client.Submit(files: [File("a.txt", Png), File("b.png", Jpeg), File("c.png", WebP)]);

        Assert.Equal(HttpStatusCode.Redirect, response.StatusCode);
        var thanks = response.Headers.Location!.ToString();
        Assert.StartsWith("/thanks/", thanks);
        Assert.Contains("has been received", await client.GetStringAsync(thanks));
        await client.GetStringAsync(thanks); // оновлення сторінки подяки нічого не надсилає
        Assert.Equal(1, Count());
        // Тип і розширення беруться з вмісту, а не з імені клієнта.
        Assert.Equal([".jpg", ".png", ".webp"], Stored().Select(Path.GetExtension).Order());
    }

    [Theory]
    [InlineData("abcd", "A description that is long enough.", "title")]
    [InlineData("Valid title", "too short", "description")]
    [InlineData("    ", "A description that is long enough.", "title")]
    public async Task Rejects_invalid_fields_and_keeps_text(string title, string description, string field)
    {
        var client = _app.Browser();
        var response = await client.Submit(title, description);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        var html = await response.Content.ReadAsStringAsync();
        Assert.Contains(description, html);
        var json = await client.Submit(title, description, json: true);
        Assert.Equal([field], (await json.Errors()).Keys);
        Assert.Equal(0, Count());
    }

    [Fact]
    public async Task Length_limits_are_inclusive_and_line_breaks_count_once()
    {
        var description = string.Join("\r\n", Enumerable.Repeat(new string('a', 999), 5)); // 4999 символів після CRLF → LF
        var response = await _app.Browser().Submit(new string('t', 120), description);
        Assert.Equal(HttpStatusCode.Redirect, response.StatusCode);
    }

    [Fact]
    public async Task Accepts_ten_files_and_rejects_the_eleventh()
    {
        var client = _app.Browser();
        var eleven = await client.Submit(files: Enumerable.Range(1, 11).Select(i => File($"{i}.png", Png)), json: true);
        Assert.Equal("No more than 10 files.", (await eleven.Errors())["files"]);
        Assert.Empty(Stored());

        var ten = await client.Submit(files: Enumerable.Range(1, 10).Select(i => File($"{i}.png", Png)));
        Assert.Equal(HttpStatusCode.Redirect, ten.StatusCode);
        Assert.Equal(10, Stored().Length);
    }

    [Fact]
    public async Task Accepts_a_file_above_default_aspnet_limits()
    {
        var big = new byte[140 * 1024 * 1024]; // більше за типові 30 МБ (Kestrel) і 128 МБ (multipart)
        Png.CopyTo(big, 0);
        var response = await _app.Browser().Submit(files: [File("big.png", big)]);

        Assert.Equal(HttpStatusCode.Redirect, response.StatusCode);
        Assert.Equal(big.Length, new FileInfo(Assert.Single(Stored())).Length);
    }

    [Theory]
    [InlineData("<svg xmlns=\"http://www.w3.org/2000/svg\"/>")]
    [InlineData("<html><script>alert(1)</script></html>")]
    [InlineData("GIF89a-------")]
    [InlineData("")]
    public async Task Rejects_fake_file_type(string content)
    {
        var fake = File("shot.png", System.Text.Encoding.UTF8.GetBytes(content), "image/png");
        var response = await _app.Browser().Submit(files: [File("ok.png", Png), fake], json: true);

        Assert.StartsWith("Only PNG, JPEG and WebP", (await response.Errors())["files"]);
        Assert.Equal(0, Count());
        Assert.Empty(Stored());
    }

    [Fact]
    public async Task Second_request_waits_five_minutes()
    {
        var client = _app.Browser("192.168.50.20");
        Assert.Equal(HttpStatusCode.Redirect, (await client.Submit()).StatusCode);

        _app.Time.Advance(TimeSpan.FromSeconds(90));
        var early = await client.Submit(files: [File("a.png", Png)], json: true);
        Assert.Equal(HttpStatusCode.TooManyRequests, early.StatusCode);
        Assert.Contains("3 min 30 s", (await early.Errors())["form"]);
        // Інший браузер з тієї самої адреси — та сама людина.
        Assert.Equal(HttpStatusCode.TooManyRequests, (await _app.Browser("192.168.50.20").Submit()).StatusCode);
        var page = await client.Submit(title: "Kept title");
        Assert.Contains("Kept title", await page.Content.ReadAsStringAsync());
        Assert.Empty(Stored());

        Assert.Equal(HttpStatusCode.Redirect, (await _app.Browser("192.168.50.21").Submit()).StatusCode);

        _app.Time.Advance(TimeSpan.FromSeconds(210));
        Assert.Equal(HttpStatusCode.Redirect, (await client.Submit()).StatusCode);
        Assert.Equal(3, Count());
    }

    [Fact]
    public async Task Behind_the_docker_gateway_the_limit_is_per_browser()
    {
        var first = _app.Browser(App.Gateway);
        Assert.Equal(HttpStatusCode.Redirect, (await first.Submit()).StatusCode);
        Assert.Equal(HttpStatusCode.TooManyRequests, (await first.Submit()).StatusCode);
        Assert.Equal(HttpStatusCode.Redirect, (await _app.Browser(App.Gateway).Submit()).StatusCode);
    }

    [Fact]
    public async Task Validation_errors_do_not_start_the_cooldown()
    {
        var client = _app.Browser();
        await client.Submit(title: "no");
        Assert.Equal(HttpStatusCode.Redirect, (await client.Submit()).StatusCode);
    }

    [Fact]
    public async Task Parallel_requests_from_one_person_create_one_record()
    {
        var responses = await Task.WhenAll(Enumerable.Range(0, 5).Select(_ => _app.Browser("10.0.0.7").Submit()));
        Assert.Single(responses, r => r.StatusCode == HttpStatusCode.Redirect);
        Assert.Equal(1, Count());
    }

    [Fact]
    public async Task Posts_without_antiforgery_token_are_rejected()
    {
        var client = _app.Browser();
        var form = new FormUrlEncodedContent(new Dictionary<string, string>
        {
            ["Title"] = "Cooldown tracker", ["Description"] = "Show raid cooldowns next to the roster.",
        });
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsync("/", form)).StatusCode);
        var setup = new FormUrlEncodedContent(new Dictionary<string, string> { ["password"] = "password1", ["repeat"] = "password1" });
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsync("/admin?handler=Setup", setup)).StatusCode);
    }

    [Fact]
    public async Task Admin_password_can_be_set_only_once()
    {
        var owner = _app.Browser();
        Assert.Contains("handler=Setup", await owner.GetStringAsync("/admin"));
        Assert.Equal(HttpStatusCode.OK, (await owner.SetPassword("short")).StatusCode);
        Assert.False(_app.Db(db => db.AdminSecrets.Any()));

        var stranger = _app.Browser();
        var staleToken = await stranger.Token("/admin"); // відкрив форму ще до того, як пароль задали
        var set = await owner.SetPassword();
        Assert.Equal(HttpStatusCode.Redirect, set.StatusCode);
        var cookie = set.Headers.GetValues("Set-Cookie").Single(c => c.StartsWith("rmf_admin="));
        Assert.Contains("httponly", cookie);
        Assert.Contains("samesite=strict", cookie);
        var hash = _app.Db(db => db.AdminSecrets.Single().PasswordHash);
        Assert.DoesNotContain("correct horse", hash);

        var second = await stranger.PostAsync("/admin?handler=Setup", new FormUrlEncodedContent(new Dictionary<string, string>
        {
            ["__RequestVerificationToken"] = staleToken, ["password"] = "hijacked1", ["repeat"] = "hijacked1",
        }));
        Assert.Equal(HttpStatusCode.Redirect, second.StatusCode);
        Assert.False(second.Headers.TryGetValues("Set-Cookie", out var cookies) && cookies.Any(c => c.StartsWith("rmf_admin=")));
        Assert.Equal(hash, _app.Db(db => db.AdminSecrets.Single().PasswordHash));
        var login = await stranger.GetStringAsync("/admin");
        Assert.Contains("handler=SignIn", login);
        Assert.DoesNotContain("handler=Setup", login);

        Assert.Contains("Wrong password", await (await stranger.Post("/admin?lang=en", "/admin?handler=SignIn&lang=en",
            ("password", "hijacked1"))).Content.ReadAsStringAsync());
        var ok = await stranger.Post("/admin", "/admin?handler=SignIn", ("password", "correct horse"));
        Assert.Equal(HttpStatusCode.Redirect, ok.StatusCode);
    }

    [Fact]
    public async Task Admin_pages_and_files_need_the_password()
    {
        await _app.Browser().Submit(title: "Secret title", files: [File("a.png", Png)]);
        var owner = _app.Browser();
        await owner.SetPassword();
        var file = _app.Db(db => db.Screenshots.Single().Id);

        var stranger = _app.Browser();
        Assert.DoesNotContain("Secret title", await stranger.GetStringAsync("/admin"));
        foreach (var url in new[] { "/admin/requests/1", $"/admin/files/{file}" })
        {
            var response = await stranger.GetAsync(url);
            Assert.Equal(HttpStatusCode.Redirect, response.StatusCode);
            Assert.Equal("/admin", response.Headers.Location!.AbsolutePath);
        }
        var token = await stranger.Token("/");
        var delete = await stranger.PostAsync("/admin/requests/1?handler=Delete",
            new FormUrlEncodedContent(new Dictionary<string, string> { ["__RequestVerificationToken"] = token }));
        Assert.Equal(HttpStatusCode.Redirect, delete.StatusCode);
        Assert.Equal(1, Count());
        var stored = Path.GetFileName(Assert.Single(Stored()));
        Assert.Equal(HttpStatusCode.NotFound, (await stranger.GetAsync("/uploads/" + stored)).StatusCode);

        var image = await owner.GetAsync($"/admin/files/{file}");
        Assert.Equal("image/png", image.Content.Headers.ContentType!.MediaType);
        Assert.Equal("nosniff", image.Headers.GetValues("X-Content-Type-Options").Single());
        Assert.Equal(Png, await image.Content.ReadAsByteArrayAsync());
    }

    [Fact]
    public async Task Resetting_the_password_signs_the_admin_out()
    {
        var owner = _app.Browser();
        await owner.SetPassword();
        _app.Db(db => { db.AdminSecrets.RemoveRange(db.AdminSecrets); return db.SaveChanges(); });
        Assert.Equal(HttpStatusCode.Redirect, (await owner.GetAsync("/admin/requests/1")).StatusCode);
        Assert.Contains("handler=Setup", await owner.GetStringAsync("/admin"));
    }

    [Fact]
    public async Task Dashboard_is_public_and_shows_the_new_status_without_screenshots()
    {
        await _app.Browser("10.0.0.1").Submit("Калькулятор DKP", "Рахувати бали після кожного боса.", [File("a.png", Png)]);
        await _app.Browser("10.0.0.2").Submit("Cooldown tracker", "<script>alert('x')</script> and more text");
        var visitor = _app.Browser();

        var list = await visitor.GetStringAsync("/features?lang=en");
        Assert.True(list.IndexOf("Cooldown tracker", StringComparison.Ordinal) < list.IndexOf("href=\"/features/1?", StringComparison.Ordinal));
        Assert.Contains("class=\"status s-New\"", list);

        var owner = _app.Browser();
        await owner.SetPassword();
        var change = await owner.Post("/admin/requests/1", "/admin/requests/1?handler=Status", ("status", "Released"));
        Assert.Equal(HttpStatusCode.Redirect, change.StatusCode);

        var released = await visitor.GetStringAsync("/features?lang=en&status=Released");
        Assert.Contains("href=\"/features/1?", released);
        Assert.DoesNotContain("href=\"/features/2?", released);
        foreach (var query in new[] { "калькулятор", "ПІСЛЯ КОЖНОГО" })
        {
            var found = await visitor.GetStringAsync("/features?q=" + Uri.EscapeDataString(query));
            Assert.Contains("href=\"/features/1?", found);
            Assert.DoesNotContain("href=\"/features/2?", found);
        }

        foreach (var url in new[] { "/features", "/features/1" })
            Assert.DoesNotContain("/admin/files/", await visitor.GetStringAsync(url));
        var item = await visitor.GetStringAsync("/features/2");
        Assert.DoesNotContain("<script>alert", item);
        Assert.Contains("&lt;script&gt;", item);
    }

    [Fact]
    public async Task Admin_deletes_a_request_with_its_files()
    {
        await _app.Browser().Submit(files: [File("a.png", Png)]);
        var owner = _app.Browser();
        await owner.SetPassword();
        var response = await owner.Post("/admin/requests/1", "/admin/requests/1?handler=Delete");

        Assert.Equal(HttpStatusCode.Redirect, response.StatusCode);
        Assert.Equal(0, Count());
        Assert.Equal(0, _app.Db(db => db.Screenshots.Count()));
        Assert.Empty(Stored());
    }

    [Fact]
    public async Task Pages_follow_lang_and_link_to_the_dashboard_in_a_new_tab()
    {
        var client = _app.Browser();
        var uk = WebUtility.HtmlDecode(await client.GetStringAsync("/?v=1.0.1&lang=uk"));
        Assert.Contains("Перевірте, чи такої фічі вже немає", uk);
        Assert.Contains("href=\"/features?lang=uk\" target=\"_blank\" rel=\"noopener\"", uk);
        var en = await client.GetStringAsync("/?lang=en");
        Assert.Contains("Check whether this feature already exists", en);
    }
}
