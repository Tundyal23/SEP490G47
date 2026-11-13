namespace CareNest_API.DTOs.CustomerSupport;

public sealed class CustomerSupportHistoryQuery
{
    public DateOnly? FromDate { get; set; }
    public DateOnly? ToDate { get; set; }
    public string? Status { get; set; }
    internal int? StatusValue { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public sealed class CustomerSupportHistoryResponse
{
    public CustomerSupportHistoryCustomerResponse Customer { get; set; } = new();
    public CustomerSupportHistorySummaryResponse Summary { get; set; } = new();
    public CustomerSupportHistoryTicketPageResponse Tickets { get; set; } = new();
    public IReadOnlyList<CustomerSupportAccountStatusHistoryItemResponse> AccountStatusHistory { get; set; } = [];
    public IReadOnlyList<CustomerSupportHistoryTimelineItemResponse> Timeline { get; set; } = [];
}

public sealed class CustomerSupportHistoryCustomerResponse
{
    public Guid Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
    public IReadOnlyList<string> Roles { get; set; } = [];
    public int Status { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public bool EmailConfirmed { get; set; }
    public DateTime? LastLoginAt { get; set; }
    public DateTime CreatedAt { get; set; }
}

public sealed class CustomerSupportHistorySummaryResponse
{
    public int TotalRequests { get; set; }
    public int OpenRequests { get; set; }
    public int ReceivedRequests { get; set; }
    public int InProgressRequests { get; set; }
    public int ResolvedRequests { get; set; }
    public int ClosedRequests { get; set; }
}

public sealed class CustomerSupportHistoryTicketPageResponse
{
    public int Total { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public IReadOnlyList<CustomerSupportHistoryTicketResponse> Items { get; set; } = [];
}

public sealed class CustomerSupportHistoryTicketResponse
{
    public Guid Id { get; set; }
    public string Category { get; set; } = string.Empty;
    public string Subject { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public string Status { get; set; } = string.Empty;
    public string StatusLabel { get; set; } = string.Empty;
    public string? Resolution { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? ResolvedAt { get; set; }
    public DateTime? ClosedAt { get; set; }
    public CustomerSupportUserResponse? AssignedSupport { get; set; }
    public IReadOnlyList<CustomerSupportRequestNoteResponse> Notes { get; set; } = [];
}

public sealed class CustomerSupportAccountStatusHistoryItemResponse
{
    public Guid Id { get; set; }
    public int PreviousStatus { get; set; }
    public string PreviousStatusLabel { get; set; } = string.Empty;
    public int NewStatus { get; set; }
    public string NewStatusLabel { get; set; } = string.Empty;
    public string Reason { get; set; } = string.Empty;
    public string ChangedByName { get; set; } = string.Empty;
    public string ChangedByEmail { get; set; } = string.Empty;
    public DateTime ChangedAt { get; set; }
}

public sealed class CustomerSupportHistoryTimelineItemResponse
{
    public string EventType { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public DateTime OccurredAt { get; set; }
    public Guid? SupportRequestId { get; set; }
}
