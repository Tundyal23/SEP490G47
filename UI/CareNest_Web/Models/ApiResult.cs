namespace CareNest_Web.Models;

public sealed class ApiResult<T>
{
    public int? StatusCode { get; init; }
    public bool Success { get; init; }
    public bool NeedsVerification { get; init; }
    public string Message { get; init; } = string.Empty;
    public T? Data { get; init; }
    public long DurationMs { get; init; }
}
