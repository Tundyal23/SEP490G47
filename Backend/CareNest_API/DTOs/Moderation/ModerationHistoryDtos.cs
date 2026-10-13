using System.Text.Json;

namespace CareNest_API.DTOs.Moderation;

public sealed class ModerationHistoryQuery
{
    public string? EntityType { get; init; }
    public string? Action { get; init; }
    public Guid? ModeratorUserId { get; init; }
    public DateTime? FromDateUtc { get; init; }
    public DateTime? ToDateUtc { get; init; }
    public string? Search { get; init; }
    public int Page { get; init; } = 1;
    public int PageSize { get; init; } = 20;
}

public class ModerationHistoryListItemResponse
{
    public Guid Id { get; init; }
    public DateTime CreatedAt { get; init; }
    public Guid? ModeratorUserId { get; init; }
    public string ModeratorName { get; init; } = string.Empty;
    public string ModeratorEmail { get; init; } = string.Empty;
    public string Action { get; init; } = string.Empty;
    public string ActionLabel { get; init; } = string.Empty;
    public string EntityType { get; init; } = string.Empty;
    public Guid? EntityId { get; init; }
    public string EntityLabel { get; init; } = string.Empty;
    public string Summary { get; init; } = string.Empty;
    public string? NotificationTitle { get; init; }
    public string? RecipientName { get; init; }
    public string? RecipientEmail { get; init; }
    public string? RecipientRole { get; init; }
}

public sealed class ModerationHistoryDetailResponse : ModerationHistoryListItemResponse
{
    public JsonElement? OldValue { get; init; }
    public JsonElement? NewValue { get; init; }
}

public sealed class ModerationHistoryListResponse
{
    public IReadOnlyList<ModerationHistoryListItemResponse> Items { get; init; } = [];
    public int TotalCount { get; init; }
    public int Page { get; init; }
    public int PageSize { get; init; }
}
