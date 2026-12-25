using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.AspNetCore.Mvc.RazorPages;
using RmfRequests.Services;

namespace RmfRequests.Pages;

public abstract class PageBase : PageModel
{
    public Text T { get; private set; } = new("uk");

    public override void OnPageHandlerSelected(PageHandlerSelectedContext context) => T = Services.Text.For(context.HttpContext.Request);
}
