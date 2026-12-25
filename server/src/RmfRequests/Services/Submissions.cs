using Microsoft.EntityFrameworkCore;
using RmfRequests.Data;

namespace RmfRequests.Services;

public record SubmitResult(int? Id, TimeSpan Wait);

/// <summary>Singleton: перевірка ліміту й запис ідуть під одним замком, тож паралельні відправлення не проходять.</summary>
public class Submissions(IServiceScopeFactory scopes, Uploads uploads, TimeProvider time)
{
    public static readonly TimeSpan Cooldown = TimeSpan.FromMinutes(5);
    private readonly SemaphoreSlim _lock = new(1, 1);

    public async Task<SubmitResult> Submit(string clientKey, string title, string description,
        IReadOnlyList<(IFormFile File, ImageType Type)> files)
    {
        await _lock.WaitAsync();
        var saved = new List<Screenshot>();
        try
        {
            await using var scope = scopes.CreateAsyncScope();
            var db = scope.ServiceProvider.GetRequiredService<AppDb>();
            var now = time.GetUtcNow().UtcDateTime;
            var last = await db.Requests.Where(r => r.ClientKey == clientKey)
                .OrderByDescending(r => r.Id).Select(r => (DateTime?)r.CreatedAt).FirstOrDefaultAsync();
            if (last is { } at && at + Cooldown - now is var wait && wait > TimeSpan.Zero)
                return new(null, wait);

            foreach (var (file, type) in files) saved.Add(await uploads.Save(file, type));
            var request = new FeatureRequest
            {
                Title = title,
                Description = description,
                SearchText = (title + "\n" + description).ToLowerInvariant(),
                CreatedAt = now,
                ClientKey = clientKey,
                Screenshots = saved,
            };
            db.Requests.Add(request);
            await db.SaveChangesAsync();
            return new(request.Id, TimeSpan.Zero);
        }
        catch
        {
            foreach (var file in saved) uploads.Delete(file.StoredName);
            throw;
        }
        finally
        {
            _lock.Release();
        }
    }
}
