using RmfRequests.Data;

namespace RmfRequests.Services;

public record ImageType(string Extension, string ContentType);

public class Uploads(string directory)
{
    public const int MaxFiles = 10;

    /// <summary>Тип визначається лише за першими байтами: ім'я та Content-Type клієнта не враховуються.</summary>
    public static async Task<ImageType?> Detect(IFormFile file)
    {
        var head = new byte[12];
        await using var stream = file.OpenReadStream();
        var read = await stream.ReadAtLeastAsync(head, head.Length, throwOnEndOfStream: false);
        ReadOnlySpan<byte> h = head.AsSpan(0, read);
        if (h.StartsWith((ReadOnlySpan<byte>)[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) return new(".png", "image/png");
        if (h.StartsWith((ReadOnlySpan<byte>)[0xFF, 0xD8, 0xFF])) return new(".jpg", "image/jpeg");
        if (h.Length >= 12 && h.StartsWith("RIFF"u8) && h[8..12].SequenceEqual("WEBP"u8)) return new(".webp", "image/webp");
        return null;
    }

    public async Task<Screenshot> Save(IFormFile file, ImageType type)
    {
        Directory.CreateDirectory(directory);
        var name = Guid.NewGuid().ToString("N") + type.Extension;
        try
        {
            await using var target = new FileStream(PathOf(name), FileMode.CreateNew);
            await file.CopyToAsync(target);
        }
        catch
        {
            Delete(name);
            throw;
        }
        return new Screenshot { StoredName = name, ContentType = type.ContentType, Size = file.Length };
    }

    public string PathOf(string storedName) => Path.Combine(directory, Path.GetFileName(storedName));

    public void Delete(string storedName) => File.Delete(PathOf(storedName));
}
