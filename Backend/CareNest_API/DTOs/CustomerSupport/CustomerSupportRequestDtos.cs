using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.CustomerSupport;

public sealed class CustomerSupportRequestListQuery
{
    public string? Status { get; set; }
    internal int? StatusValue { get; set; }
    public bool Mine { get; set; }
    public Guid? AssignedSupportUserId { get; set; }
    public Guid? RequesterUserId { get; set; }
    public DateOnly? CreatedFrom { get; set; }
    public DateOnly? CreatedTo { get; set; }
    public string? Search { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public sealed class CreateCustomerSupportRequest
{
    [Required]
    public Guid RequesterUserId { get; set; }

    [Required, StringLength(100, MinimumLength = 2)]
    public string Category { get; set; } = string.Empty;

    [Required, StringLength(400, MinimumLength = 2)]
    public string Subject { get; set; } = string.Empty;

    [Required, StringLength(4000, MinimumLength = 5)]
    public string Description { get; set; } = string.Empty;

    public Guid? RelatedEntityId { get; set; }

    [StringLength(100)]
    public string? RelatedEntityType { get; set; }
}

public sealed class AssignCustomerSupportRequest
{
    [Required]
    public Guid AssignedSupportUserId { get; set; }
}

public sealed class UpdateCustomerSupportRequestStatus
{
    [Required]
    public string Status { get; set; } = string.Empty;

    [StringLength(2000)]
    public string? Resolution { get; set; }
}

public sealed class AddCustomerSupportRequestNote
{
    [Required, StringLength(4000, MinimumLength = 1)]
    public string Content { get; set; } = string.Empty;

    public bool IsInternal { get; set; } = true;
}

public sealed class CustomerSupportUserResponse
{
    public Guid Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
}

public sealed class CustomerSupportRequestListResponse
{
    public int Total { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public IReadOnlyList<CustomerSupportRequestListItemResponse> Items { get; set; } = [];
}

public class CustomerSupportRequestListItemResponse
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
    public CustomerSupportUserResponse Requester { get; set; } = new();
    public CustomerSupportUserResponse? AssignedSupport { get; set; }
}

public sealed class CustomerSupportRequestNoteResponse
{
    public Guid Id { get; set; }
    public string Content { get; set; } = string.Empty;
    public bool IsInternal { get; set; }
    public DateTime CreatedAt { get; set; }
    public CustomerSupportUserResponse Author { get; set; } = new();
}

public sealed class CustomerSupportRequestTimelineItemResponse
{
    public string EventType { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public DateTime OccurredAt { get; set; }
}

public sealed class CustomerSupportRequestDetailResponse : CustomerSupportRequestListItemResponse
{
    public string Description { get; set; } = string.Empty;
    public string? Resolution { get; set; }
    public Guid? RelatedEntityId { get; set; }
    public string? RelatedEntityType { get; set; }
    public IReadOnlyList<CustomerSupportRequestNoteResponse> Notes { get; set; } = [];
    public IReadOnlyList<CustomerSupportRequestTimelineItemResponse> Timeline { get; set; } = [];
}
