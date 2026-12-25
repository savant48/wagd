using System.Security.Claims;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using RmfRequests.Data;

namespace RmfRequests.Services;

public class AdminAuth(AppDb db)
{
    public const int MinPasswordLength = 8;
    private static readonly PasswordHasher<AdminSecret> Hasher = new();

    public Task<bool> HasPassword() => db.AdminSecrets.AnyAsync();

    /// <summary>false, якщо пароль уже задано (зокрема паралельним запитом).</summary>
    public async Task<bool> SetInitialPassword(string password)
    {
        if (await HasPassword()) return false;
        var secret = new AdminSecret { Id = 1, Stamp = Guid.NewGuid().ToString("N") };
        secret.PasswordHash = Hasher.HashPassword(secret, password);
        db.AdminSecrets.Add(secret);
        try
        {
            await db.SaveChangesAsync();
            return true;
        }
        catch (DbUpdateException)
        {
            db.ChangeTracker.Clear();
            return false;
        }
    }

    public async Task<bool> Verify(string password)
    {
        var secret = await db.AdminSecrets.AsNoTracking().SingleOrDefaultAsync();
        return secret is not null
            && Hasher.VerifyHashedPassword(secret, secret.PasswordHash, password) != PasswordVerificationResult.Failed;
    }

    public async Task SignIn(HttpContext http)
    {
        var secret = await db.AdminSecrets.AsNoTracking().SingleAsync();
        var identity = new ClaimsIdentity([new Claim("stamp", secret.Stamp)], CookieAuthenticationDefaults.AuthenticationScheme);
        await http.SignInAsync(new ClaimsPrincipal(identity), new AuthenticationProperties { IsPersistent = true });
    }

    /// <summary>Після скидання пароля в базі старі cookie перестають діяти.</summary>
    public static async Task Validate(CookieValidatePrincipalContext context)
    {
        var db = context.HttpContext.RequestServices.GetRequiredService<AppDb>();
        var stamp = context.Principal?.FindFirstValue("stamp");
        if (!await db.AdminSecrets.AnyAsync(s => s.Stamp == stamp)) context.RejectPrincipal();
    }
}
