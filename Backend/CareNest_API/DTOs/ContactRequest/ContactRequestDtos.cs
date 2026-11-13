namespace CareNest_API.DTOs.ContactRequest;

public sealed class CreateContactRequestRequest
{
    public Guid CaregiverProfileId { get; set; }
    public string? Message { get; set; }
}

public sealed class RespondContactRequestRequest
{
    public int Action { get; set; }
    public string? ResponseMessage { get; set; }
}

public sealed class ContactRequestListQuery
{
    public int? Status { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public sealed class ContactRequestPartyResponse
{
    public Guid ProfileId { get; set; }
    public Guid UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
}

public sealed class ContactRequestResponse
{
    public Guid Id { get; set; }
    public int Status { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public string? Message { get; set; }
    public string? ResponseMessage { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? RespondedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public bool CanCancel { get; set; }
    public bool CanRespond { get; set; }
    public ContactRequestPartyResponse Family { get; set; } = new();
    public ContactRequestPartyResponse Caregiver { get; set; } = new();
}

public sealed class ContactRequestListResponse
{
    public IReadOnlyList<ContactRequestResponse> Items { get; set; } = [];
    public int Total { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
}
