using System.IO.Compression;
using System.Net;
using System.Text;

namespace RmfRequests.Tests;

public class FakeGitHub : HttpMessageHandler
{
    public string Commit { get; set; } = new('a', 40);
    public bool Down { get; set; }
    public int RefRequests { get; private set; }
    public int Downloads { get; private set; }
    public Dictionary<string, string> Files { get; } = new()
    {
        ["pack_curseforge.py"] = "paths.extend((\n        \"Media/Icon.tga\",\n        \"Media/Round/Fill.tga\",\n    ))\n",
        ["README.md"] = "not packed",
        ["server/secret.txt"] = "not packed",
        ["RaidManagerForever_Dev/Developer.lua"] = "not packed",
        ["RaidManagerForever_Shopping/RaidManagerForever_Shopping.toc"] = "Shopping.lua\n",
        ["RaidManagerForever_Shopping/Shopping.lua"] = "-- shop",
        ["RaidManagerForever/RaidManagerForever.toc"] = "\uFEFF## Version: 1.3.1\r\n## Title: x\r\n\r\nCore.lua\r\nSub\\UI.lua\r\n",
        ["RaidManagerForever/Core.lua"] = "-- core",
        ["RaidManagerForever/Sub/UI.lua"] = "-- ui",
        ["RaidManagerForever/Unlisted.lua"] = "not packed",
        ["RaidManagerForever/Media/Icon.tga"] = "icon",
        ["RaidManagerForever/Media/Round/Fill.tga"] = "fill",
    };

    protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancel)
    {
        if (Down) throw new HttpRequestException("GitHub is down");
        var url = request.RequestUri!.ToString();
        HttpContent content;
        if (url == "https://github.com/savant48/wagd.git/info/refs?service=git-upload-pack")
        {
            RefRequests++;
            content = new StringContent($"001e# service=git-upload-pack\n0000003f{Commit} refs/heads/master\n0000");
        }
        else if (url == $"https://codeload.github.com/savant48/wagd/zip/{Commit}")
        {
            Downloads++;
            var buffer = new MemoryStream();
            using (var zip = new ZipArchive(buffer, ZipArchiveMode.Create, leaveOpen: true))
                foreach (var (path, text) in Files)
                {
                    using var entry = zip.CreateEntry($"wagd-{Commit}/{path}").Open();
                    entry.Write(Encoding.UTF8.GetBytes(text));
                }
            content = new ByteArrayContent(buffer.ToArray());
        }
        else return Task.FromResult(new HttpResponseMessage(HttpStatusCode.NotFound));
        return Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK) { Content = content });
    }
}
