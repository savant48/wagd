using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace RmfRequests.Data;

public enum RequestStatus { New, InProgress, Done, Released, Rejected }

public class FeatureRequest
{
    public int Id { get; set; }
    public string Title { get; set; } = "";
    public string Description { get; set; } = "";
    /// <summary>Заголовок і опис у нижньому регістрі: пошук без урахування регістру, зокрема для кирилиці.</summary>
    public string SearchText { get; set; } = "";
    public RequestStatus Status { get; set; }
    public DateTime CreatedAt { get; set; }
    /// <summary>Хто надіслав (IP або cookie) для обмеження «раз на 5 хвилин».</summary>
    public string ClientKey { get; set; } = "";
    public List<Screenshot> Screenshots { get; set; } = [];
}

public class Screenshot
{
    public int Id { get; set; }
    public int FeatureRequestId { get; set; }
    public string StoredName { get; set; } = "";
    public string ContentType { get; set; } = "";
    public long Size { get; set; }
}

/// <summary>Єдиний рядок з Id = 1: первинний ключ не дає задати пароль двічі.</summary>
public class AdminSecret
{
    public int Id { get; set; }
    public string PasswordHash { get; set; } = "";
    public string Stamp { get; set; } = "";
}

public class AppDb(DbContextOptions<AppDb> options) : DbContext(options)
{
    public DbSet<FeatureRequest> Requests => Set<FeatureRequest>();
    public DbSet<Screenshot> Screenshots => Set<Screenshot>();
    public DbSet<AdminSecret> AdminSecrets => Set<AdminSecret>();

    protected override void OnModelCreating(ModelBuilder model)
    {
        model.Entity<FeatureRequest>(e =>
        {
            e.Property(x => x.Title).HasMaxLength(120);
            e.Property(x => x.Status).HasConversion<string>().HasMaxLength(20);
            e.Property(x => x.ClientKey).HasMaxLength(100);
            e.HasIndex(x => x.ClientKey);
        });
        model.Entity<AdminSecret>().Property(x => x.Id).ValueGeneratedNever();
    }
}

/// <summary>Лише для `dotnet ef`: з'єднання під час генерації міграцій не відкривається.</summary>
public class DesignTimeDb : IDesignTimeDbContextFactory<AppDb>
{
    public AppDb CreateDbContext(string[] args) =>
        new(new DbContextOptionsBuilder<AppDb>().UseNpgsql("Host=localhost").Options);
}
