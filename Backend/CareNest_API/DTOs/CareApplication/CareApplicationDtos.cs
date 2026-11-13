namespace CareNest_API.DTOs.CareApplication;

public sealed class ReviewCareApplicationRequest
{
    public int Action { get; set; }
    public string? RejectionReason { get; set; }
}

public sealed class CaregiverApplicationItemResponse
{
    public Guid Id { get; set; }
    public Guid CareRequestId { get; set; }
    public Guid FamilyUserId { get; set; }
    public string CareRequestTitle { get; set; } = string.Empty;
    public string FamilyName { get; set; } = string.Empty;
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Location { get; set; }
    public int Status { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public bool CanWithdraw { get; set; }
    public DateTime AppliedAt { get; set; }
    public DateTime? ReviewedAt { get; set; }
    public DateTime? WithdrawnAt { get; set; }
    public string? RejectionReason { get; set; }
}

public sealed class CaregiverApplicationListResponse
{
    public IReadOnlyList<CaregiverApplicationItemResponse> Items { get; set; } = [];
    public int Total { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
}

public sealed class CaregiverApplicationHistoryQuery
{
    public int? Status { get; set; }
    public string? Search { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 10;
}

public sealed class CaregiverInApplicationResponse
{
    public Guid ProfileId { get; set; }
    public Guid UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public string? PhoneNumber { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public int? YearsOfExperience { get; set; }
    public decimal? ExpectedRateMin { get; set; }
    public decimal? ExpectedRateMax { get; set; }
    public int VerificationStatus { get; set; }
}

public sealed class FamilyApplicationItemResponse
{
    public Guid Id { get; set; }
    public int Status { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public DateTime AppliedAt { get; set; }
    public DateTime? ReviewedAt { get; set; }
    public DateTime? WithdrawnAt { get; set; }
    public string? RejectionReason { get; set; }
    public bool CanReview { get; set; }
    public CaregiverInApplicationResponse Caregiver { get; set; } = new();
}

public sealed class FamilyCareApplicationsResponse
{
    public Guid CareRequestId { get; set; }
    public string CareRequestTitle { get; set; } = string.Empty;
    public int CareRequestStatus { get; set; }
    public int ModerationStatus { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Location { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? PublishedAt { get; set; }
    public DateTime? ExpiresAt { get; set; }
    public int TotalApplications { get; set; }
    public int PendingApplications { get; set; }
    public IReadOnlyList<FamilyApplicationItemResponse> Applications { get; set; } = [];
}

public sealed class ApplyCareRequestResult
{
    public bool IsSuccess { get; init; }
    public string? ErrorCode { get; init; }
    public string? Message { get; init; }
    public Guid ApplicationId { get; init; }
    public Guid CareRequestId { get; init; }
    public Guid FamilyUserId { get; init; }
    public bool IsReapplied { get; init; }
}

public sealed class ReviewCareApplicationResult
{
    public bool IsSuccess { get; init; }
    public string? ErrorCode { get; init; }
    public string? Message { get; init; }
    public Guid ApplicationId { get; init; }
    public Guid CareRequestId { get; init; }
    public int Status { get; init; }
    public string StatusLabel { get; init; } = string.Empty;
    public DateTime? ReviewedAt { get; init; }
    public string? RejectionReason { get; init; }
    public Guid CaregiverUserId { get; init; }
}

public sealed class CaregiverApplicationRelationshipResponse
{
    public bool HasApprovedApplication { get; init; }
}
