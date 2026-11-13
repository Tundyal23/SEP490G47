namespace CareNest_API.DTOs.Admin;

public sealed class SystemAnnouncementListQuery
{
    public string? Search { get; init; }
    public bool? IsArchived { get; init; }
    public int Page { get; init; } = 1;
    public int PageSize { get; init; } = 20;
}

public sealed class CreateSystemAnnouncementRequest
{
    public string Title { get; init; } = string.Empty;
    public string Content { get; init; } = string.Empty;
    public string TargetType { get; init; } = "All";
    public string? TargetRole { get; init; }
}

public sealed class UpdateSystemAnnouncementRequest
{
    public string Title { get; init; } = string.Empty;
    public string Content { get; init; } = string.Empty;
}

public sealed class UpdateSystemAnnouncementStatusRequest
{
    public bool IsArchived { get; init; }
    public string Reason { get; init; } = string.Empty;
}

public class SystemAnnouncementListItemResponse
{
    public Guid Id { get; init; }
    public string Title { get; init; } = string.Empty;
    public string ContentPreview { get; init; } = string.Empty;
    public string TargetType { get; init; } = "All";
    public string? TargetRole { get; init; }
    public bool IsArchived { get; init; }
    public int RecipientCount { get; init; }
    public int ReadCount { get; init; }
    public int UnreadCount { get; init; }
    public DateTime CreatedAt { get; init; }
    public DateTime? UpdatedAt { get; init; }
}

public sealed class SystemAnnouncementDetailResponse : SystemAnnouncementListItemResponse
{
    public string Content { get; init; } = string.Empty;
    public Guid? CreatedBy { get; init; }
    public Guid? UpdatedBy { get; init; }
}

public sealed class SystemAnnouncementListResponse
{
    public IReadOnlyList<SystemAnnouncementListItemResponse> Items { get; init; } = [];
    public int TotalCount { get; init; }
    public int Page { get; init; }
    public int PageSize { get; init; }
}
