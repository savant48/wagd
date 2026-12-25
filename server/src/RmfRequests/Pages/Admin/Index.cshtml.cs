using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using RmfRequests.Data;
using RmfRequests.Services;

namespace RmfRequests.Pages.Admin;

public record AdminRow(int Id, string Title, RequestStatus Status, DateTime CreatedAt, int Screenshots);

public class IndexModel(AppDb db, AdminAuth auth) : PageBase
{
    public bool SignedIn => User.Identity?.IsAuthenticated == true;
    public bool HasPassword { get; private set; }
    public string? Error { get; private set; }
    public List<AdminRow> Items { get; private set; } = [];

    public async Task<IActionResult> OnGetAsync() => await Show();

    public async Task<IActionResult> OnPostSetupAsync(string? password, string? repeat)
    {
        if (await auth.HasPassword()) return Back();
        if ((password?.Length ?? 0) < AdminAuth.MinPasswordLength) Error = T.PasswordTooShort;
        else if (password != repeat) Error = T.PasswordMismatch;
        else
        {
            if (await auth.SetInitialPassword(password!)) await auth.SignIn(HttpContext);
            return Back();
        }
        return await Show();
    }

    public async Task<IActionResult> OnPostSignInAsync(string? password)
    {
        if (await auth.Verify(password ?? ""))
        {
            await auth.SignIn(HttpContext);
            return Back();
        }
        await Task.Delay(TimeSpan.FromSeconds(1)); // сповільнює перебір
        Error = T.WrongPassword;
        return await Show();
    }

    public async Task<IActionResult> OnPostSignOutAsync()
    {
        await HttpContext.SignOutAsync();
        return Back();
    }

    private IActionResult Back() => Redirect("/admin?lang=" + T.Lang);

    private async Task<IActionResult> Show()
    {
        HasPassword = await auth.HasPassword();
        if (SignedIn)
            Items = await db.Requests.AsNoTracking().OrderByDescending(r => r.Id)
                .Select(r => new AdminRow(r.Id, r.Title, r.Status, r.CreatedAt, r.Screenshots.Count)).ToListAsync();
        return Page();
    }
}
