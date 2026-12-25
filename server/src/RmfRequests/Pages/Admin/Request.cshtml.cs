using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using RmfRequests.Data;
using RmfRequests.Services;

namespace RmfRequests.Pages.Admin;

[Authorize]
public class RequestModel(AppDb db, Uploads uploads) : PageBase
{
    public FeatureRequest Item { get; private set; } = null!;

    public async Task<IActionResult> OnGetAsync(int id)
    {
        if (await Load(id) is not { } item) return NotFound();
        Item = item;
        return Page();
    }

    public async Task<IActionResult> OnPostStatusAsync(int id, RequestStatus status)
    {
        if (!ModelState.IsValid || !Enum.IsDefined(status)) return BadRequest();
        if (await Load(id) is not { } item) return NotFound();
        item.Status = status;
        await db.SaveChangesAsync();
        return Redirect($"/admin/requests/{id}?lang={T.Lang}");
    }

    public async Task<IActionResult> OnPostDeleteAsync(int id)
    {
        if (await Load(id) is not { } item) return NotFound();
        db.Requests.Remove(item);
        await db.SaveChangesAsync();
        foreach (var shot in item.Screenshots) uploads.Delete(shot.StoredName);
        return Redirect("/admin?lang=" + T.Lang);
    }

    private Task<FeatureRequest?> Load(int id) =>
        db.Requests.Include(r => r.Screenshots.OrderBy(s => s.Id)).SingleOrDefaultAsync(r => r.Id == id);
}
