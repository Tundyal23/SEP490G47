using CareNest_API.DTOs.CareRequest;

namespace CareNest_API.DTOs.CareApplication;

public sealed class ManagerApplicationListQuery
{
    public int? Status { get; set; }
    public Guid? CareRequestId { get; set; }
    public Guid? FamilyUserId { get; set; }
    public Guid? CaregiverUserId { get; set; }
    public string? Search { get; set; }
    public DateTime? FromDateUtc { get; set; }
    public DateTime? ToDateUtc { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public sealed class ManagerBookingListQuery
{
    public Guid? CareRequestId { get; set; }
    public Guid? FamilyUserId { get; set; }
    public Guid? CaregiverUserId { get; set; }
    public bool? Confirmed { get; set; }
    public string? Lifecycle { get; set; }
    public string? Search { get; set; }
    public DateOnly? StartFrom { get; set; }
    public DateOnly? StartTo { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public sealed class ManagerApplicationBookingOverviewResponse
{
    public int TotalApplications { get; set; }
    public int PendingApplications { get; set; }
    public int ApprovedApplications { get; set; }
    public int RejectedApplications { get; set; }
    public int WithdrawnApplications { get; set; }
    public int ApprovedApplicationsWithoutBooking { get; set; }
    public int TotalBookings { get; set; }
    public int PendingConfirmationBookings { get; set; }
    public int UpcomingBookings { get; set; }
    public int ActiveBookings { get; set; }
    public int CompletedBookings { get; set; }
}

public sealed class ManagerApplicationListResponse
{
    public int Total { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public IReadOnlyList<ManagerApplicationListItemResponse> Items { get; set; } = [];
}

public sealed class ManagerBookingListResponse
{
    public int Total { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public IReadOnlyList<ManagerBookingListItemResponse> Items { get; set; } = [];
}

public sealed class ManagerPersonResponse
{
    public Guid UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
}

public sealed class ManagerCareRequestReferenceResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Location { get; set; }
}

public sealed class ManagerCareRequestDetailResponse
{
    public string Description { get; set; } = string.Empty;
    public int CareType { get; set; }
    public decimal? RateMin { get; set; }
    public decimal? RateMax { get; set; }
    public int RateType { get; set; }
    public bool RateNegotiable { get; set; }
    public int? NumberOfElders { get; set; }
    public int? MinCaregiverAge { get; set; }
    public int? MaxCaregiverAge { get; set; }
    public DateTime? PublishedAt { get; set; }
    public DateTime? ExpiresAt { get; set; }
    public IReadOnlyList<CareRequestScheduleSlotResponse> ScheduleSlots { get; set; } = [];
    public IReadOnlyList<CareRequestSkillResponse> Requirements { get; set; } = [];
}

public sealed class ManagerContractSummaryResponse
{
    public Guid Id { get; set; }
    public int Status { get; set; }
    public bool SignedByFamily { get; set; }
    public DateTime? FamilySignedAt { get; set; }
    public bool SignedByCaregiver { get; set; }
    public DateTime? CaregiverSignedAt { get; set; }
    public DateTime? SignedAt { get; set; }
}

public sealed class ManagerBookingSummaryResponse
{
    public Guid Id { get; set; }
    public DateOnly StartDate { get; set; }
    public DateOnly? EndDate { get; set; }
    public int Status { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public bool IsConfirmed { get; set; }
    public string Lifecycle { get; set; } = string.Empty;
    public string LifecycleLabel { get; set; } = string.Empty;
    public DateTime? FamilyConfirmedAt { get; set; }
    public DateTime? CaregiverConfirmedAt { get; set; }
    public DateTime? CaregiverDeclinedAt { get; set; }
    public string? CaregiverDeclineReason { get; set; }
    public decimal? AgreedRate { get; set; }
    public ManagerContractSummaryResponse? LatestContract { get; set; }
}

public class ManagerApplicationListItemResponse
{
    public Guid Id { get; set; }
    public int Status { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public DateTime AppliedAt { get; set; }
    public DateTime? ReviewedAt { get; set; }
    public DateTime? WithdrawnAt { get; set; }
    public string? RejectionReason { get; set; }
    public ManagerCareRequestReferenceResponse CareRequest { get; set; } = new();
    public ManagerPersonResponse Family { get; set; } = new();
    public ManagerPersonResponse Caregiver { get; set; } = new();
    public IReadOnlyList<ManagerBookingSummaryResponse> Bookings { get; set; } = [];
}

public sealed class ManagerApplicationDetailResponse : ManagerApplicationListItemResponse
{
    public int CaregiverVerificationStatus { get; set; }
    public int? CaregiverYearsOfExperience { get; set; }
    public ManagerCareRequestDetailResponse CareRequestDetail { get; set; } = new();
    public string? ElderCharacteristic { get; set; }
    public byte? ElderCareLevel { get; set; }
    public string? ElderSpecialNeeds { get; set; }
    public string? ElderNotes { get; set; }
}

public class ManagerBookingListItemResponse
{
    public Guid Id { get; set; }
    public Guid CareApplicationId { get; set; }
    public DateOnly StartDate { get; set; }
    public DateOnly? EndDate { get; set; }
    public int Status { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public bool IsConfirmed { get; set; }
    public string Lifecycle { get; set; } = string.Empty;
    public string LifecycleLabel { get; set; } = string.Empty;
    public DateTime? FamilyConfirmedAt { get; set; }
    public DateTime? CaregiverConfirmedAt { get; set; }
    public DateTime? CaregiverDeclinedAt { get; set; }
    public string? CaregiverDeclineReason { get; set; }
    public decimal? AgreedRate { get; set; }
    public ManagerCareRequestReferenceResponse CareRequest { get; set; } = new();
    public ManagerPersonResponse Family { get; set; } = new();
    public ManagerPersonResponse Caregiver { get; set; } = new();
    public ManagerContractSummaryResponse? LatestContract { get; set; }
}

public sealed class ManagerBookingDetailResponse : ManagerBookingListItemResponse
{
    public int? ContractDuration { get; set; }
    public int ApplicationStatus { get; set; }
    public string ApplicationStatusLabel { get; set; } = string.Empty;
    public DateTime ApplicationCreatedAt { get; set; }
    public DateTime? ApplicationReviewedAt { get; set; }
}
