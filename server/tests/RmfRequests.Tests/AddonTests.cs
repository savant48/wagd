using System.IO.Compression;
using System.Net;

namespace RmfRequests.Tests;

public sealed class AddonTests : IDisposable
{
    private readonly App _app = new();

    public void Dispose() => _app.Dispose();

    private async Task<(string Name, string[] Entries)> Download()
    {
        var response = await _app.Browser().GetAsync("/addon.zip");
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Equal("application/zip", response.Content.Headers.ContentType!.MediaType);
        using var zip = new ZipArchive(await response.Content.ReadAsStreamAsync());
        return (response.Content.Headers.ContentDisposition!.FileName!.Trim('"'), zip.Entries.Select(e => e.FullName).ToArray());
    }

    private void NewCommit(string version)
    {
        _app.GitHub.Commit = new string('b', 40);
        _app.GitHub.Files["RaidManagerForever/RaidManagerForever.toc"] = $"## Version: {version}\nCore.lua\n";
    }

    [Fact]
    public async Task Zip_holds_the_addon_with_its_module_and_is_named_by_toc_version()
    {
        var (name, entries) = await Download();

        Assert.Equal("RaidManagerForever-1.3.1.zip", name);
        Assert.Equal([
            "RaidManagerForever/RaidManagerForever.toc", "RaidManagerForever/Core.lua", "RaidManagerForever/Sub/UI.lua",
            "RaidManagerForever/Media/Icon.tga", "RaidManagerForever/Media/Round/Fill.tga",
            "RaidManagerForever_Shopping/RaidManagerForever_Shopping.toc", "RaidManagerForever_Shopping/Shopping.lua",
        ], entries);
    }

    [Fact]
    public async Task GitHub_is_asked_once_a_minute_and_downloads_only_new_commits()
    {
        await Download();
        await Download();
        Assert.Equal((1, 1), (_app.GitHub.RefRequests, _app.GitHub.Downloads));

        _app.Time.Advance(TimeSpan.FromSeconds(61));
        await Download();
        Assert.Equal((2, 1), (_app.GitHub.RefRequests, _app.GitHub.Downloads));

        NewCommit("1.4.0");
        _app.Time.Advance(TimeSpan.FromSeconds(61));
        Assert.Equal("RaidManagerForever-1.4.0.zip", (await Download()).Name);
        Assert.Equal(2, _app.GitHub.Downloads);
        Assert.Single(Directory.GetFiles(Path.Combine(_app.DataDir, "addon")));
    }

    [Fact]
    public async Task Last_archive_is_served_while_GitHub_is_down_or_the_commit_is_broken()
    {
        await Download();
        _app.Time.Advance(TimeSpan.FromMinutes(5));
        _app.GitHub.Down = true;
        Assert.Equal("RaidManagerForever-1.3.1.zip", (await Download()).Name);

        _app.GitHub.Down = false;
        NewCommit("1.4.0");
        _app.GitHub.Files.Remove("RaidManagerForever/Core.lua");
        _app.Time.Advance(TimeSpan.FromMinutes(5));
        Assert.Equal("RaidManagerForever-1.3.1.zip", (await Download()).Name);
    }

    [Fact]
    public async Task Without_an_archive_an_unreachable_GitHub_is_an_error_until_it_returns()
    {
        _app.GitHub.Down = true;
        var response = await _app.Browser().GetAsync("/addon.zip?lang=en");
        Assert.Equal(HttpStatusCode.ServiceUnavailable, response.StatusCode);
        Assert.Contains("cannot be fetched", await response.Content.ReadAsStringAsync());

        _app.GitHub.Down = false;
        _app.Time.Advance(TimeSpan.FromSeconds(61));
        await Download();
    }

    [Theory]
    [InlineData("/?lang=uk")]
    [InlineData("/features?lang=uk")]
    [InlineData("/thanks/1?lang=uk")]
    [InlineData("/admin?lang=uk")]
    public async Task Every_page_offers_the_download_in_the_header(string url)
    {
        var html = WebUtility.HtmlDecode(await _app.Browser().GetStringAsync(url));
        Assert.Contains("href=\"/addon.zip?lang=uk\">Завантажити аддон</a>", html);
    }
}
