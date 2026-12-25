using Microsoft.AspNetCore.Mvc;
using RmfRequests.Data;

namespace RmfRequests.Pages.Features;

public class ItemModel(AppDb db) : PageBase
{
    public FeatureRequest Item { get; private set; } = null!;

    public async Task<IActionResult> OnGetAsync(int id)
    {
        if (await db.Requests.FindAsync(id) is not { } item) return NotFound();
        Item = item;
        return Page();
    }
}
