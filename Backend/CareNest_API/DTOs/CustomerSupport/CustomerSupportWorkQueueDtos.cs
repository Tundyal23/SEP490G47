namespace CareNest_API.DTOs.CustomerSupport;

public sealed class CustomerSupportWorkQueueResponse
{
    public DateTime GeneratedAt { get; set; }
    public CustomerSupportWorkQueueSummaryResponse Summary { get; set; } = new();
    public IReadOnlyList<CustomerSupportWorkQueueItemResponse> PriorityItems { get; set; } = [];
}

public sealed class CustomerSupportWorkQueueSummaryResponse
{
    public int ReceivedRequests { get; set; }
    public int InProgressRequests { get; set; }
    public int MyOpenRequests { get; set; }
    public int UnassignedOpenRequests { get; set; }
    public int OverdueOpenRequests { get; set; }
}

public sealed class CustomerSupportWorkQueueItemResponse
{
    public Guid Id { get; set; }
    public string Category { get; set; } = string.Empty;
    public string Subject { get; set; } = string.Empty;
    public string Status { get; set; } = string.Empty;
    public string StatusLabel { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
    public bool IsOverdue { get; set; }
    public bool IsAssignedToMe { get; set; }
    public bool IsUnassigned { get; set; }
    public CustomerSupportUserResponse Requester { get; set; } = new();
    public CustomerSupportUserResponse? AssignedSupport { get; set; }
}
