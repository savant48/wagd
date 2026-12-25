using Microsoft.AspNetCore.Mvc;
using RmfRequests.Services;

namespace RmfRequests.Pages;

[DisableRequestSizeLimit]
public class IndexModel(Submissions submissions, ClientKeys clients) : PageBase
{
    [BindProperty] public string? Title { get; set; }
    [BindProperty] public string? Description { get; set; }
    public Dictionary<string, string> Errors { get; } = [];

    public void OnGet() => clients.Ensure(HttpContext);

    public async Task<IActionResult> OnPostAsync()
    {
        var title = (Title ?? "").Trim();
        // Браузер надсилає переноси як CRLF, а maxlength рахує їх за один символ.
        var description = (Description ?? "").ReplaceLineEndings("\n").Trim();
        if (title.Length is < 5 or > 120) Errors["title"] = T.TitleError;
        if (description.Length is < 20 or > 5000) Errors["description"] = T.DescriptionError;

        var posted = Request.Form.Files.Where(f => f.Length > 0 || f.FileName.Length > 0).ToList();
        var files = new List<(IFormFile, ImageType)>();
        if (posted.Count > Uploads.MaxFiles) Errors["files"] = T.TooManyFiles;
        else
            foreach (var file in posted)
            {
                if (await Uploads.Detect(file) is { } type) files.Add((file, type));
                else
                {
                    Errors["files"] = $"{T.BadFile} ({file.FileName})";
                    break;
                }
            }

        var status = 400;
        if (Errors.Count == 0)
        {
            var result = await submissions.Submit(clients.Get(HttpContext), title, description, files);
            if (result.Id is { } id)
            {
                var url = $"/thanks/{id}?lang={T.Lang}";
                return WantsJson ? new JsonResult(new { redirect = url }) : Redirect(url);
            }
            Errors["form"] = T.TooSoon(result.Wait);
            status = 429;
        }

        if (WantsJson) return new JsonResult(new { errors = Errors }) { StatusCode = status };
        Response.StatusCode = status;
        return Page();
    }

    private bool WantsJson => Request.Headers.Accept.ToString().StartsWith("application/json");
}
