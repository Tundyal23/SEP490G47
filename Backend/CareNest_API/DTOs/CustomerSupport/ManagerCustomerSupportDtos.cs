namespace CareNest_API.DTOs.CustomerSupport;

public sealed class ManagerCustomerSupportListQuery
{
    public string? Status { get; set; }
    internal int? StatusValue { get; set; }
    public Guid? AssignedSupportUserId { get; set; }
    public Guid? RequesterUserId { get; set; }
    public DateOnly? CreatedFrom { get; set; }
    public DateOnly? CreatedTo { get; set; }
    public string? Search { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public sealed class ManagerCustomerSupportOverviewResponse
{
    public int TotalRequests { get; set; }
    public int ReceivedRequests { get; set; }
    public int InProgressRequests { get; set; }
    public int ResolvedRequests { get; set; }
    public int ClosedRequests { get; set; }
    public int UnassignedRequests { get; set; }
    public int OverdueOpenRequests { get; set; }
}

public sealed class ManagerCustomerSupportUserResponse
{
    public Guid Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
}

public sealed class ManagerCustomerSupportListResponse
{
    public int Total { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public IReadOnlyList<ManagerCustomerSupportRequestListItemResponse> Items { get; set; } = [];
}

public class ManagerCustomerSupportRequestListItemResponse
{
    public Guid Id { get; set; }
    public string Category { get; set; } = string.Empty;
    public string Subject { get; set; } = string.Empty;
    public string Status { get; set; } = string.Empty;
    public string StatusLabel { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
    public DateTime? ResolvedAt { get; set; }
    public DateTime? ClosedAt { get; set; }
    public bool IsOverdue { get; set; }
    public ManagerCustomerSupportUserResponse Requester { get; set; } = new();
    public ManagerCustomerSupportUserResponse? AssignedSupport { get; set; }
}

public sealed class ManagerCustomerSupportNoteResponse
{
    public Guid Id { get; set; }
    public string Content { get; set; } = string.Empty;
    public bool IsInternal { get; set; }
    public DateTime CreatedAt { get; set; }
    public ManagerCustomerSupportUserResponse Author { get; set; } = new();
}

public sealed class ManagerCustomerSupportTimelineItemResponse
{
    public string EventType { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public DateTime OccurredAt { get; set; }
}

public sealed class ManagerCustomerSupportRequestDetailResponse : ManagerCustomerSupportRequestListItemResponse
{
    public string Description { get; set; } = string.Empty;
    public string? Resolution { get; set; }
    public Guid? RelatedEntityId { get; set; }
    public string? RelatedEntityType { get; set; }
    public IReadOnlyList<ManagerCustomerSupportNoteResponse> Notes { get; set; } = [];
    public IReadOnlyList<ManagerCustomerSupportTimelineItemResponse> Timeline { get; set; } = [];
}

public sealed class ManagerCustomerSupportStaffPerformanceResponse
{
    public ManagerCustomerSupportUserResponse Staff { get; set; } = new();
    public int TotalAssignedRequests { get; set; }
    public int OpenRequests { get; set; }
    public int CompletedRequests { get; set; }
    public int OverdueOpenRequests { get; set; }
    public double? AverageResolutionHours { get; set; }
    public double CompletionRatePercent { get; set; }
}
