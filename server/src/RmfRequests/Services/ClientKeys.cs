using System.Net;
using System.Net.NetworkInformation;

namespace RmfRequests.Services;

/// <summary>Адреси, за якими не можна відрізнити людей: шлюзи контейнера (docker-proxy).</summary>
public class Gateways(IEnumerable<IPAddress> addresses)
{
    private readonly HashSet<IPAddress> _set = [.. addresses];

    public bool Contains(IPAddress address) => _set.Contains(address);

    public static Gateways FromSystem() => new(NetworkInterface.GetAllNetworkInterfaces()
        .SelectMany(n => n.GetIPProperties().GatewayAddresses)
        .Select(g => g.Address));
}

/// <summary>
/// Людину визначаємо за IP. Якщо замість справжньої адреси видно шлюз Docker чи loopback,
/// рахуємо за cookie браузера, щоб ліміт не став спільним на всіх.
/// </summary>
public class ClientKeys(Gateways gateways)
{
    private const string Cookie = "rmf_client";

    public string Get(HttpContext http)
    {
        var id = Ensure(http);
        var ip = http.Connection.RemoteIpAddress;
        if (ip is { IsIPv4MappedToIPv6: true }) ip = ip.MapToIPv4();
        return ip is null || IPAddress.IsLoopback(ip) || gateways.Contains(ip) ? "c:" + id : "ip:" + ip;
    }

    public string Ensure(HttpContext http)
    {
        if (http.Items[Cookie] is string known) return known;
        var id = http.Request.Cookies[Cookie];
        if (!Guid.TryParseExact(id, "N", out _))
        {
            id = Guid.NewGuid().ToString("N");
            http.Response.Cookies.Append(Cookie, id, new CookieOptions
            {
                HttpOnly = true,
                SameSite = SameSiteMode.Lax,
                IsEssential = true,
                MaxAge = TimeSpan.FromDays(365),
            });
        }
        http.Items[Cookie] = id;
        return id!;
    }
}
