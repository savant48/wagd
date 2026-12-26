using System.IO.Compression;
using System.Text.RegularExpressions;

namespace RmfRequests.Services;

public record AddonArchive(string Commit, string FileName, string Path);

/// <summary>
/// ZIP аддона зі свіжого коміту публічного репозиторію. Склад той самий, що в pack_curseforge.py:
/// TOC, перелічені в ньому файли та "Media/…" зі скрипта (скрипт лише читається, не запускається).
/// GitHub питаємо не частіше разу на хвилину; якщо він недоступний, віддаємо останній зібраний архів.
/// </summary>
public partial class AddonPackage(IHttpClientFactory clients, TimeProvider time, ILogger<AddonPackage> log,
    string directory, string repository, string branch)
{
    public const string Client = "github";
    public static readonly TimeSpan CheckInterval = TimeSpan.FromMinutes(1);
    private const string Addon = "RaidManagerForever";
    // Необов’язкові модулі: кожна тека йде в архів цілком, як і в pack_curseforge.py.
    private static readonly string[] Modules = ["RaidManagerForever_Shopping"];
    private readonly SemaphoreSlim _lock = new(1, 1);
    private DateTimeOffset? _checked;

    /// <summary>null, якщо архіву ще не було, а зібрати новий не вдалося.</summary>
    public async Task<AddonArchive?> Get()
    {
        await _lock.WaitAsync();
        try
        {
            var cached = Cached();
            if (_checked is { } at && time.GetUtcNow() - at < CheckInterval) return cached;
            try
            {
                var commit = await LatestCommit();
                if (cached?.Commit != commit) cached = await Build(commit);
            }
            catch (Exception e) when (e is HttpRequestException or TaskCanceledException or IOException
                or InvalidDataException or UnauthorizedAccessException)
            {
                log.LogWarning(e, "Не вдалося оновити архів аддона з {Repository}", repository);
            }
            _checked = time.GetUtcNow();
            return cached;
        }
        finally
        {
            _lock.Release();
        }
    }

    // Файл зветься RaidManagerForever-<версія>_<коміт>.zip, тож після перезапуску стан читається з теки.
    private AddonArchive? Cached()
    {
        if (!Directory.Exists(directory)) return null;
        var file = new DirectoryInfo(directory).GetFiles("*.zip").OrderByDescending(f => f.LastWriteTimeUtc).FirstOrDefault();
        if (file is null) return null;
        var name = System.IO.Path.GetFileNameWithoutExtension(file.Name);
        var split = name.LastIndexOf('_');
        return new(name[(split + 1)..], name[..split] + ".zip", file.FullName);
    }

    /// <summary>Список гілок git: на відміну від REST API GitHub, не має ліміту 60 запитів на годину.</summary>
    private async Task<string> LatestCommit()
    {
        using var client = clients.CreateClient(Client);
        var refs = await client.GetStringAsync($"https://github.com/{repository}.git/info/refs?service=git-upload-pack");
        var match = Regex.Match(refs, $@"([0-9a-f]{{40}}) refs/heads/{Regex.Escape(branch)}\n");
        return match.Success ? match.Groups[1].Value : throw new InvalidDataException($"Гілки {branch} немає у відповіді GitHub.");
    }

    private async Task<AddonArchive> Build(string commit)
    {
        using var client = clients.CreateClient(Client);
        var bytes = await client.GetByteArrayAsync($"https://codeload.github.com/{repository}/zip/{commit}");
        using var source = new ZipArchive(new MemoryStream(bytes), ZipArchiveMode.Read);
        // GitHub кладе все в теку <репозиторій>-<коміт>/.
        var root = source.Entries.FirstOrDefault()?.FullName.Split('/')[0] + "/";
        ZipArchiveEntry Find(string path) =>
            source.GetEntry(root + path) ?? throw new InvalidDataException($"У репозиторії немає {path}.");
        string Read(string path)
        {
            using var reader = new StreamReader(Find(path).Open()); // BOM відкидається
            return reader.ReadToEnd();
        }

        var toc = $"{Addon}.toc";
        var lines = Read($"{Addon}/{toc}").Split('\n').Select(l => l.Trim()).ToList();
        var version = lines.FirstOrDefault(l => l.StartsWith("## Version:"))?["## Version:".Length..].Trim() ?? "";
        if (!VersionFormat().IsMatch(version)) throw new InvalidDataException($"Хибна версія в {toc}.");

        var paths = lines.Where(l => l.Length > 0 && !l.StartsWith('#')).Select(l => l.Replace('\\', '/'))
            .Prepend(toc)
            .Concat(MediaPath().Matches(Read("pack_curseforge.py")).Select(m => m.Groups[1].Value))
            .Distinct().ToList();
        if (paths.Any(p => p.StartsWith('/') || p.Contains(':') || p.Split('/').Contains("..")))
            throw new InvalidDataException("Шлях виходить за межі теки аддона.");

        Directory.CreateDirectory(directory);
        var target = System.IO.Path.Combine(directory, $"{Addon}-{version}_{commit}.zip");
        var temporary = target + ".tmp";
        using (var archive = new ZipArchive(File.Create(temporary), ZipArchiveMode.Create))
        {
            foreach (var path in paths)
            {
                await using var from = Find($"{Addon}/{path}").Open();
                await using var to = archive.CreateEntry($"{Addon}/{path}", CompressionLevel.Optimal).Open();
                await from.CopyToAsync(to);
            }
            foreach (var entry in source.Entries.Where(e => !e.FullName.EndsWith('/')
                && Modules.Any(m => e.FullName.StartsWith($"{root}{m}/", StringComparison.Ordinal))))
            {
                var path = entry.FullName[root.Length..];
                if (path.Split('/').Contains("..")) throw new InvalidDataException("Шлях виходить за межі теки аддона.");
                await using var from = entry.Open();
                await using var to = archive.CreateEntry(path, CompressionLevel.Optimal).Open();
                await from.CopyToAsync(to);
            }
        }
        File.Move(temporary, target, overwrite: true);
        File.SetLastWriteTimeUtc(target, time.GetUtcNow().UtcDateTime);

        foreach (var old in Directory.GetFiles(directory).Where(f => f != target))
        {
            // Старий файл може ще завантажуватися (Windows не дасть його видалити).
            try { File.Delete(old); }
            catch (IOException) { }
        }
        return new(commit, $"{Addon}-{version}.zip", target);
    }

    [GeneratedRegex(@"^[0-9][A-Za-z0-9.+-]*$")]
    private static partial Regex VersionFormat();

    [GeneratedRegex("\"(Media/[^\"]+)\"")]
    private static partial Regex MediaPath();
}
