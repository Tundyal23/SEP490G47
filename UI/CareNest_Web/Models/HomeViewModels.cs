using CareNest_Web.Models.Auth;
using CareNest_Web.Models.Family;

namespace CareNest_Web.Models;

public sealed class SystemStatusViewModel
{
    public string ApiBaseUrl { get; init; } = string.Empty;
    public ApiResult<object> Database { get; init; } = new();
    public IReadOnlyList<CaregiverSearchItem> Caregivers { get; init; } = [];
    public IReadOnlyList<FaqItem> Faqs { get; init; } = [];
}

public sealed class SessionViewModel
{
    public WebUser User { get; init; } = new();
    public DateTimeOffset ExpiresAt { get; init; }
    public ApiResult<object> ProfileCheck { get; init; } = new();
}
