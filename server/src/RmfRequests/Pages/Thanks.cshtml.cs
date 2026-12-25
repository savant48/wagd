namespace RmfRequests.Pages;

public class ThanksModel : PageBase
{
    public int Id { get; private set; }

    public void OnGet(int id) => Id = id;
}
