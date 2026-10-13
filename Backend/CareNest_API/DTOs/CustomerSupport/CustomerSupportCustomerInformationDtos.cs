namespace CareNest_API.DTOs.CustomerSupport;

public sealed class CustomerInformationSearchQuery
{
    public string? Search { get; set; }
    public string? Role { get; set; }
    public string? Status { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;

    internal string? NormalizedRole { get; set; }
    internal int? StatusValue { get; set; }
}

public sealed class CustomerInformationPageQuery
{
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public sealed class CustomerInformationCustomerResponse
{
    public Guid Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
    public string? AvatarUrl { get; set; }
    public IReadOnlyList<string> Roles { get; set; } = [];
    public int Status { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public bool EmailConfirmed { get; set; }
    public DateTime? LastLoginAt { get; set; }
    public DateTime CreatedAt { get; set; }
}

public sealed class CustomerInformationLookupResponse
{
    public int Total { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public IReadOnlyList<CustomerInformationCustomerResponse> Items { get; set; } = [];
}

public sealed class CustomerInformationOverviewResponse
{
    public CustomerInformationCustomerResponse Customer { get; set; } = new();
    public CustomerInformationProfileResponse Profile { get; set; } = new();
    public CustomerInformationSummaryResponse Summary { get; set; } = new();
}

public sealed class CustomerInformationProfileResponse
{
    public CustomerInformationFamilyProfileResponse? Family { get; set; }
    public CustomerInformationCaregiverProfileResponse? Caregiver { get; set; }
}

public sealed class CustomerInformationFamilyProfileResponse
{
    public string? FamilyDescription { get; set; }
    public int? NumberOfElders { get; set; }
}

public sealed class CustomerInformationCaregiverProfileResponse
{
    public string? Bio { get; set; }
    public int? YearsOfExperience { get; set; }
    public int? EducationLevel { get; set; }
    public string EducationLevelLabel { get; set; } = string.Empty;
    public decimal? ExpectedRateMin { get; set; }
    public decimal? ExpectedRateMax { get; set; }
    public int RateType { get; set; }
    public int VerificationStatus { get; set; }
    public string VerificationStatusLabel { get; set; } = string.Empty;
    public DateTime? VerifiedAt { get; set; }
    public decimal? AverageRating { get; set; }
    public int TotalReviews { get; set; }
    public int ProfileCompleteness { get; set; }
    public IReadOnlyList<CustomerInformationSkillResponse> Skills { get; set; } = [];
}

public sealed class CustomerInformationSkillResponse
{
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public int? ProficiencyLevel { get; set; }
}

public sealed class CustomerInformationSummaryResponse
{
    public int CareRequestCount { get; set; }
    public int ApplicationCount { get; set; }
    public int ContractCount { get; set; }
    public int NotificationCount { get; set; }
    public int UnreadNotificationCount { get; set; }
}

public sealed class CustomerInformationPageResponse<T>
{
    public int Total { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public IReadOnlyList<T> Items { get; set; } = [];
}

public sealed class CustomerInformationCareRequestResponse
{
    public Guid Id { get; set; }
    public string Relationship { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Location { get; set; }
    public int Status { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public int ModerationStatus { get; set; }
    public string ModerationStatusLabel { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
    public DateTime? PublishedAt { get; set; }
}

public sealed class CustomerInformationApplicationResponse
{
    public Guid Id { get; set; }
    public string Relationship { get; set; } = string.Empty;
    public int Status { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public string? RejectionReason { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? ReviewedAt { get; set; }
    public DateTime? WithdrawnAt { get; set; }
    public Guid CareRequestId { get; set; }
    public string CareRequestTitle { get; set; } = string.Empty;
    public CustomerInformationPartyResponse Family { get; set; } = new();
    public CustomerInformationPartyResponse Caregiver { get; set; } = new();
}

public sealed class CustomerInformationContractResponse
{
    public Guid Id { get; set; }
    public Guid BookingRecordId { get; set; }
    public string Relationship { get; set; } = string.Empty;
    public int Status { get; set; }
    public bool SignedByFamily { get; set; }
    public bool SignedByCaregiver { get; set; }
    public string SignatureState { get; set; } = string.Empty;
    public string Lifecycle { get; set; } = string.Empty;
    public DateOnly StartDate { get; set; }
    public DateOnly? EndDate { get; set; }
    public DateTime CreatedAt { get; set; }
    public string CareRequestTitle { get; set; } = string.Empty;
    public CustomerInformationPartyResponse Family { get; set; } = new();
    public CustomerInformationPartyResponse Caregiver { get; set; } = new();
}

public sealed class CustomerInformationPartyResponse
{
    public Guid UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
}

public sealed class CustomerInformationNotificationResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public int Type { get; set; }
    public string TypeLabel { get; set; } = string.Empty;
    public bool IsRead { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? ReadAt { get; set; }
    public Guid? RelatedEntityId { get; set; }
    public string? RelatedEntityType { get; set; }
}
