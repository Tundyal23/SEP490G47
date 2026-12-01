using CareNest_API.DTOs.Booking;

namespace CareNest_API.DTOs.Contract;

public sealed class ManagerContractListQuery
{
    public string? SignatureState { get; set; }
    public string? Lifecycle { get; set; }
    public Guid? FamilyUserId { get; set; }
    public Guid? CaregiverUserId { get; set; }
    public Guid? CareRequestId { get; set; }
    public Guid? BookingId { get; set; }
    public DateOnly? StartFrom { get; set; }
    public DateOnly? StartTo { get; set; }
    public string? Search { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public sealed class ManagerContractOverviewResponse
{
    public int TotalContracts { get; set; }
    public int PendingSignatureContracts { get; set; }
    public int FullySignedContracts { get; set; }
    public int UpcomingContracts { get; set; }
    public int ActiveContracts { get; set; }
    public int CompletedContracts { get; set; }
}

public sealed class ManagerContractListResponse
{
    public int Total { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public IReadOnlyList<ManagerContractListItemResponse> Items { get; set; } = [];
}

public sealed class ManagerContractPersonResponse
{
    public Guid UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
}

public sealed class ManagerContractCareRequestResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Location { get; set; }
}

public class ManagerContractListItemResponse
{
    public Guid Id { get; set; }
    public Guid BookingRecordId { get; set; }
    public Guid? ContractTemplateId { get; set; }
    public string? ContractTemplateName { get; set; }
    public string? ContractTemplateVersion { get; set; }
    public int Status { get; set; }
    public string SignatureState { get; set; } = string.Empty;
    public string SignatureStateLabel { get; set; } = string.Empty;
    public string Lifecycle { get; set; } = string.Empty;
    public string LifecycleLabel { get; set; } = string.Empty;
    public bool SignedByFamily { get; set; }
    public DateTime? FamilySignedAt { get; set; }
    public bool SignedByCaregiver { get; set; }
    public DateTime? CaregiverSignedAt { get; set; }
    public DateTime? SignedAt { get; set; }
    public DateTime CreatedAt { get; set; }
    public bool HasPdfFile { get; set; }
    public DateOnly StartDate { get; set; }
    public DateOnly? EndDate { get; set; }
    public decimal? AgreedRate { get; set; }
    public int? RateType { get; set; }
    public int? ContractDuration { get; set; }
    public DateTime? FamilyConfirmedAt { get; set; }
    public DateTime? CaregiverConfirmedAt { get; set; }
    public ManagerContractPersonResponse Family { get; set; } = new();
    public ManagerContractPersonResponse Caregiver { get; set; } = new();
    public ManagerContractCareRequestResponse CareRequest { get; set; } = new();
}

public sealed class ManagerContractDetailResponse : ManagerContractListItemResponse
{
    public string ContractContent { get; set; } = string.Empty;
    public string? PdfUrl { get; set; }
    public IReadOnlyList<ContractScheduleSlotResponse> ScheduleSlots { get; set; } = [];
}
