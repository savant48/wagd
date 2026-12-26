using RmfRequests.Data;

namespace RmfRequests.Services;

/// <summary>Підписи сторінок двома мовами.</summary>
public class Text(string lang)
{
    public string Lang { get; } = lang;
    private string L(string uk, string en) => Lang == "en" ? en : uk;

    public static Text For(HttpRequest request)
    {
        var lang = request.Query["lang"].ToString();
        if (lang is not ("uk" or "en"))
            lang = request.Headers.AcceptLanguage.ToString().StartsWith("en", StringComparison.OrdinalIgnoreCase) ? "en" : "uk";
        return new Text(lang);
    }

    public string FormTitle => L("Запропонувати фічу", "Request a feature");
    public string CheckFirst => L("Перевірте, чи такої фічі вже немає", "Check whether this feature already exists");
    public string AllRequests => L("Усі запити", "All requests");
    public string NewRequest => L("Новий запит", "New request");
    public string TitleLabel => L("Заголовок", "Title");
    public string DescriptionLabel => L("Опис", "Description");
    public string Screenshots => L("Скріншоти", "Screenshots");
    public string ScreenshotsHint => L("До 10 файлів PNG, JPEG або WebP. Виберіть, перетягніть сюди чи вставте з буфера (Ctrl+V).",
        "Up to 10 PNG, JPEG or WebP files. Choose, drop here or paste from the clipboard (Ctrl+V).");
    public string Send => L("Надіслати", "Send");
    public string Sending => L("Надсилаю…", "Sending…");
    public string Remove => L("Видалити", "Remove");
    public string SendFailed => L("Не вдалося надіслати. Перевірте з'єднання та спробуйте ще раз.",
        "Could not send. Check your connection and try again.");

    public string TitleError => L("Заголовок: від 5 до 120 символів.", "Title: 5 to 120 characters.");
    public string DescriptionError => L("Опис: від 20 до 5000 символів.", "Description: 20 to 5000 characters.");
    public string TooManyFiles => L("Не більше 10 файлів.", "No more than 10 files.");
    public string BadFile => L("Дозволені лише PNG, JPEG і WebP.", "Only PNG, JPEG and WebP are allowed.");
    public string TooSoon(TimeSpan wait)
    {
        var seconds = (int)Math.Ceiling(wait.TotalSeconds);
        return L($"Новий запит можна надіслати через {seconds / 60} хв {seconds % 60} с.",
            $"You can send another request in {seconds / 60} min {seconds % 60} s.");
    }

    public string Thanks => L("Дякуємо!", "Thank you!");
    public string Received(int id) => L($"Ваш запит №{id} отримано.", $"Your request #{id} has been received.");

    public string Download => L("Завантажити аддон", "Download addon");
    public string DownloadFailed => L("Зараз не вдається отримати аддон із GitHub. Спробуйте за кілька хвилин.",
        "The addon cannot be fetched from GitHub right now. Try again in a few minutes.");

    public string Status => L("Статус", "Status");
    public string AnyStatus => L("Усі статуси", "All statuses");
    public string Search => L("Пошук", "Search");
    public string Find => L("Знайти", "Find");
    public string Date => L("Дата", "Date");
    public string Nothing => L("Запитів не знайдено.", "No requests found.");
    public string Back => L("← До списку", "← Back to the list");

    public string StatusName(RequestStatus status) => status switch
    {
        RequestStatus.InProgress => L("У роботі", "In progress"),
        RequestStatus.Done => L("Зроблено", "Done"),
        RequestStatus.Released => L("Випущено", "Released"),
        RequestStatus.Rejected => L("Відхилено", "Rejected"),
        _ => L("Новий", "New"),
    };

    public string Admin => L("Адмінка", "Admin");
    public string Password => L("Пароль", "Password");
    public string RepeatPassword => L("Пароль ще раз", "Repeat password");
    public string SetPassword => L("Задати пароль", "Set password");
    public string SetPasswordHint => L("Пароль ще не заданий. Задайте його — і ви станете адміном. Щонайменше 8 символів.",
        "No password yet. Set one to become the admin. At least 8 characters.");
    public string PasswordTooShort => L("Щонайменше 8 символів.", "At least 8 characters.");
    public string PasswordMismatch => L("Паролі не збігаються.", "Passwords do not match.");
    public string WrongPassword => L("Неправильний пароль.", "Wrong password.");
    public string SignIn => L("Увійти", "Sign in");
    public string SignOut => L("Вийти", "Sign out");
    public string Save => L("Зберегти", "Save");
    public string Delete => L("Видалити запит", "Delete request");
    public string ConfirmDelete => L("Так, видалити разом із файлами", "Yes, delete it with its files");
}
