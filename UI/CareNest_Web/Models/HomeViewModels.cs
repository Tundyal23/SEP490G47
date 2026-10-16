using CareNest_Web.Models.Auth;

namespace CareNest_Web.Models;

public sealed class SystemStatusViewModel
{
    public string ApiBaseUrl { get; init; } = string.Empty;
    public ApiResult<object> Database { get; init; } = new();
}

public sealed class SessionViewModel
{
    public WebUser User { get; init; } = new();
    public DateTimeOffset ExpiresAt { get; init; }
    public ApiResult<object> ProfileCheck { get; init; } = new();
}
