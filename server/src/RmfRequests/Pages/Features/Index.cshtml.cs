using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using RmfRequests.Data;

namespace RmfRequests.Pages.Features;

public record Row(int Id, string Title, RequestStatus Status, DateTime CreatedAt);

public class IndexModel(AppDb db) : PageBase
{
    [BindProperty(SupportsGet = true)] public RequestStatus? Status { get; set; }
    [BindProperty(SupportsGet = true)] public string? Q { get; set; }
    public List<Row> Items { get; private set; } = [];

    public async Task OnGetAsync()
    {
        var query = db.Requests.AsNoTracking();
        if (Status is { } status) query = query.Where(r => r.Status == status);
        if (!string.IsNullOrWhiteSpace(Q))
        {
            var needle = Q.Trim().ToLowerInvariant();
            query = query.Where(r => r.SearchText.Contains(needle));
        }
        Items = await query.OrderByDescending(r => r.Id)
            .Select(r => new Row(r.Id, r.Title, r.Status, r.CreatedAt)).ToListAsync();
    }
}
