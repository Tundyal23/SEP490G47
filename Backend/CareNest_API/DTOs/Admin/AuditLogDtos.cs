using System.Text.Json;

namespace CareNest_API.DTOs.Admin;

public sealed class AdminAuditLogQuery
{
    public string? RoleGroup { get; init; }
    public string? Action { get; init; }
    public string? EntityType { get; init; }
    public Guid? ActorUserId { get; init; }
    public Guid? EntityId { get; init; }
    public DateTime? FromDateUtc { get; init; }
    public DateTime? ToDateUtc { get; init; }
    public string? Search { get; init; }
    public int Page { get; init; } = 1;
    public int PageSize { get; init; } = 20;
}

public class AdminAuditLogListItemResponse
{
    public Guid Id { get; init; }
    public DateTime CreatedAt { get; init; }
    public Guid? ActorUserId { get; init; }
    public string ActorName { get; init; } = string.Empty;
    public string ActorEmail { get; init; } = string.Empty;
    public string RoleGroup { get; init; } = string.Empty;
    public string Action { get; init; } = string.Empty;
    public string ActionLabel { get; init; } = string.Empty;
    public string EntityType { get; init; } = string.Empty;
    public Guid? EntityId { get; init; }
    public string Summary { get; init; } = string.Empty;
}

public sealed class AdminAuditLogPayloadResponse
{
    public JsonElement? Value { get; init; }
    public bool IsUnavailable { get; init; }
}

public sealed class AdminAuditLogDetailResponse : AdminAuditLogListItemResponse
{
    public AdminAuditLogPayloadResponse? OldValue { get; init; }
    public AdminAuditLogPayloadResponse? NewValue { get; init; }
}

public sealed class AdminAuditLogListResponse
{
    public IReadOnlyList<AdminAuditLogListItemResponse> Items { get; init; } = [];
    public int TotalCount { get; init; }
    public int Page { get; init; }
    public int PageSize { get; init; }
}

public sealed class AdminAuditLogFilterOptionsResponse
{
    public IReadOnlyList<string> RoleGroups { get; init; } = [];
    public IReadOnlyList<string> Actions { get; init; } = [];
    public IReadOnlyList<string> EntityTypes { get; init; } = [];
}
