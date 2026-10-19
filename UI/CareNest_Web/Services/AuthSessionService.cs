using System.Text.Json;
using CareNest_Web.Models.Auth;

namespace CareNest_Web.Services;

public sealed class AuthSessionService(IHttpContextAccessor contextAccessor, CareNestApiClient api)
{
    private const string SessionKey = "CareNestAuth";
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);
    private ISession Session => contextAccessor.HttpContext?.Session
        ?? throw new InvalidOperationException("HTTP session is unavailable.");

    public WebSession? Get()
    {
        var json = Session.GetString(SessionKey);
        if (string.IsNullOrEmpty(json)) return null;
        try { return JsonSerializer.Deserialize<WebSession>(json, JsonOptions); }
        catch (JsonException) { Clear(); return null; }
    }

    public void Save(WebSession session) =>
        Session.SetString(SessionKey, JsonSerializer.Serialize(session, JsonOptions));

    public void Clear() => Session.Remove(SessionKey);

    public async Task<WebSession?> GetValidAsync(CancellationToken cancellationToken)
    {
        var session = Get();
        if (session is null) return null;
        if (session.ExpiresAt > DateTimeOffset.UtcNow.AddSeconds(30)) return session;
        return await RefreshAsync(session, cancellationToken);
    }

    public async Task<WebSession?> RefreshAsync(WebSession session, CancellationToken cancellationToken)
    {
        var result = await api.RefreshAsync(session, cancellationToken);
        if (!result.Success || result.Data is null)
        {
            Clear();
            return null;
        }
        Save(result.Data);
        return result.Data;
    }
}
