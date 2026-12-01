using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.Booking;

public sealed class CreateBookingRequest
{
    [Required]
    public Guid CareApplicationId { get; set; }

    [Required]
    public DateOnly StartDate { get; set; }

    [Required]
    public DateOnly EndDate { get; set; }

    [Range(typeof(decimal), "0.01", "9999999999999999")]
    public decimal? AgreedRate { get; set; }

    [MinLength(1, ErrorMessage = "Vui lòng chọn ít nhất một ca làm việc.")]
    public List<ContractScheduleSlotRequest> ScheduleSlots { get; set; } = [];
}

public sealed class CreateDirectHireBookingRequest
{
    [Required]
    public DateOnly StartDate { get; set; }

    [Required]
    public DateOnly EndDate { get; set; }

    [Required]
    [Range(typeof(decimal), "0.01", "9999999999999999")]
    public decimal? AgreedRate { get; set; }

    [Required]
    public Guid ElderProfileId { get; set; }

    [Range(1, 10, ErrorMessage = "Loại chăm sóc không hợp lệ.")]
    public int CareType { get; set; }

    [StringLength(2000)]
    public string? Description { get; set; }

    [MinLength(1, ErrorMessage = "Vui lòng chọn ít nhất một ca làm việc.")]
    public List<ContractScheduleSlotRequest> ScheduleSlots { get; set; } = [];
}

public sealed class UpdateBookingRequest
{
    [Required]
    public DateOnly StartDate { get; set; }

    [Required]
    public DateOnly EndDate { get; set; }

    [Range(typeof(decimal), "0.01", "9999999999999999")]
    public decimal? AgreedRate { get; set; }

    [MinLength(1, ErrorMessage = "Vui lòng chọn ít nhất một ca làm việc.")]
    public List<ContractScheduleSlotRequest> ScheduleSlots { get; set; } = [];
}

public sealed class ContractScheduleSlotRequest
{
    [Range(0, 6, ErrorMessage = "Ngày trong tuần phải từ 0 (Chủ nhật) đến 6 (Thứ bảy).")]
    public int DayOfWeek { get; set; }

    [Range(0, 3, ErrorMessage = "Khung giờ phải từ 0 (sáng) đến 3 (đêm).")]
    public int TimeSlot { get; set; }
}

public sealed class ContractScheduleSlotResponse
{
    public Guid Id { get; init; }
    public int DayOfWeek { get; init; }
    public string DayOfWeekLabel { get; init; } = string.Empty;
    public int TimeSlot { get; init; }
    public string TimeSlotLabel { get; init; } = string.Empty;
}

public sealed class RespondBookingRequest
{
    public bool Accept { get; set; }

    [StringLength(500)]
    public string? DeclineReason { get; set; }
}

public sealed class BookingListQuery
{
    public int? Status { get; set; }
    [Range(1, int.MaxValue)] public int Page { get; set; } = 1;
    [Range(1, 100)] public int PageSize { get; set; } = 20;
}

public sealed class FamilyCareAgreementListQuery
{
    public int? Status { get; set; }
    public int? BookingStatus { get; set; }
    [StringLength(200)] public string? Search { get; set; }
    public DateOnly? FromDate { get; set; }
    public DateOnly? ToDate { get; set; }
    [Range(1, int.MaxValue)] public int Page { get; set; } = 1;
    [Range(1, 100)] public int PageSize { get; set; } = 20;
}

public sealed class CaregiverCareAgreementListQuery
{
    public int? Status { get; set; }
    public int? BookingStatus { get; set; }
    [StringLength(200)] public string? Search { get; set; }
    public DateOnly? FromDate { get; set; }
    public DateOnly? ToDate { get; set; }
    [Range(1, int.MaxValue)] public int Page { get; set; } = 1;
    [Range(1, 100)] public int PageSize { get; set; } = 20;
}

public sealed class BookingPartyResponse
{
    public Guid ProfileId { get; init; }
    public Guid UserId { get; init; }
    public string FullName { get; init; } = string.Empty;
    public string? AvatarUrl { get; init; }
}

public sealed class CareAgreementResponse
{
    public Guid Id { get; init; }
    public Guid? ContractTemplateId { get; init; }
    public string? ContractTemplateName { get; init; }
    public string? ContractTemplateVersion { get; init; }
    public string ContractContent { get; init; } = string.Empty;
    public int Status { get; init; }
    public string StatusLabel { get; init; } = string.Empty;
    public bool SignedByFamily { get; init; }
    public DateTime? FamilySignedAt { get; init; }
    public bool SignedByCaregiver { get; init; }
    public DateTime? CaregiverSignedAt { get; init; }
    public DateTime? SignedAt { get; init; }
    public bool CanCurrentUserSign { get; init; }
    public bool CanDownloadPdf { get; init; }
    public IReadOnlyList<ContractScheduleSlotResponse> ScheduleSlots { get; init; } = [];
}

public sealed class FamilyCareAgreementListItemResponse
{
    public Guid Id { get; init; }
    public Guid BookingId { get; init; }
    public Guid CareRequestId { get; init; }
    public string CareRequestTitle { get; init; } = string.Empty;
    public BookingPartyResponse Caregiver { get; init; } = new();
    public DateOnly StartDate { get; init; }
    public DateOnly? EndDate { get; init; }
    public decimal? AgreedRate { get; init; }
    public int RateType { get; init; }
    public int BookingStatus { get; init; }
    public string BookingStatusLabel { get; init; } = string.Empty;
    public string Lifecycle { get; init; } = string.Empty;
    public string LifecycleLabel { get; init; } = string.Empty;
    public int Status { get; init; }
    public string StatusLabel { get; init; } = string.Empty;
    public bool SignedByFamily { get; init; }
    public DateTime? FamilySignedAt { get; init; }
    public bool SignedByCaregiver { get; init; }
    public DateTime? CaregiverSignedAt { get; init; }
    public DateTime? SignedAt { get; init; }
    public bool CanCurrentUserSign { get; init; }
    public bool CanReviewCaregiver { get; init; }
    public Guid? ReviewId { get; init; }
    public DateTime CreatedAt { get; init; }
}

public sealed class FamilyCareAgreementDetailResponse
{
    public Guid Id { get; init; }
    public Guid BookingId { get; init; }
    public Guid CareRequestId { get; init; }
    public string CareRequestTitle { get; init; } = string.Empty;
    public BookingPartyResponse Family { get; init; } = new();
    public BookingPartyResponse Caregiver { get; init; } = new();
    public DateOnly StartDate { get; init; }
    public DateOnly? EndDate { get; init; }
    public int? ContractDuration { get; init; }
    public decimal? AgreedRate { get; init; }
    public int RateType { get; init; }
    public int BookingStatus { get; init; }
    public string BookingStatusLabel { get; init; } = string.Empty;
    public string Lifecycle { get; init; } = string.Empty;
    public string LifecycleLabel { get; init; } = string.Empty;
    public string? CaregiverDeclineReason { get; init; }
    public Guid? ContractTemplateId { get; init; }
    public string? ContractTemplateName { get; init; }
    public string? ContractTemplateVersion { get; init; }
    public string ContractContent { get; init; } = string.Empty;
    public int Status { get; init; }
    public string StatusLabel { get; init; } = string.Empty;
    public bool SignedByFamily { get; init; }
    public DateTime? FamilySignedAt { get; init; }
    public bool SignedByCaregiver { get; init; }
    public DateTime? CaregiverSignedAt { get; init; }
    public DateTime? SignedAt { get; init; }
    public bool CanCurrentUserSign { get; init; }
    public bool CanReviewCaregiver { get; init; }
    public Guid? ReviewId { get; init; }
    public bool CanDownloadPdf { get; init; }
    public IReadOnlyList<ContractScheduleSlotResponse> ScheduleSlots { get; init; } = [];
    public DateTime CreatedAt { get; init; }
}

public sealed class FamilyCareAgreementListResponse
{
    public IReadOnlyList<FamilyCareAgreementListItemResponse> Items { get; init; } = [];
    public int Total { get; init; }
    public int Page { get; init; }
    public int PageSize { get; init; }
}

public sealed class CaregiverCareAgreementListItemResponse
{
    public Guid Id { get; init; }
    public Guid BookingId { get; init; }
    public Guid CareRequestId { get; init; }
    public string CareRequestTitle { get; init; } = string.Empty;
    public BookingPartyResponse Family { get; init; } = new();
    public DateOnly StartDate { get; init; }
    public DateOnly? EndDate { get; init; }
    public decimal? AgreedRate { get; init; }
    public int RateType { get; init; }
    public int BookingStatus { get; init; }
    public string BookingStatusLabel { get; init; } = string.Empty;
    public string Lifecycle { get; init; } = string.Empty;
    public string LifecycleLabel { get; init; } = string.Empty;
    public int Status { get; init; }
    public string StatusLabel { get; init; } = string.Empty;
    public bool SignedByFamily { get; init; }
    public DateTime? FamilySignedAt { get; init; }
    public bool SignedByCaregiver { get; init; }
    public DateTime? CaregiverSignedAt { get; init; }
    public DateTime? SignedAt { get; init; }
    public bool CanCurrentUserSign { get; init; }
    public DateTime CreatedAt { get; init; }
}

public sealed class CaregiverCareAgreementDetailResponse
{
    public Guid Id { get; init; }
    public Guid BookingId { get; init; }
    public Guid CareRequestId { get; init; }
    public string CareRequestTitle { get; init; } = string.Empty;
    public BookingPartyResponse Family { get; init; } = new();
    public BookingPartyResponse Caregiver { get; init; } = new();
    public DateOnly StartDate { get; init; }
    public DateOnly? EndDate { get; init; }
    public int? ContractDuration { get; init; }
    public decimal? AgreedRate { get; init; }
    public int RateType { get; init; }
    public int BookingStatus { get; init; }
    public string BookingStatusLabel { get; init; } = string.Empty;
    public string Lifecycle { get; init; } = string.Empty;
    public string LifecycleLabel { get; init; } = string.Empty;
    public string? CaregiverDeclineReason { get; init; }
    public Guid? ContractTemplateId { get; init; }
    public string? ContractTemplateName { get; init; }
    public string? ContractTemplateVersion { get; init; }
    public string ContractContent { get; init; } = string.Empty;
    public int Status { get; init; }
    public string StatusLabel { get; init; } = string.Empty;
    public bool SignedByFamily { get; init; }
    public DateTime? FamilySignedAt { get; init; }
    public bool SignedByCaregiver { get; init; }
    public DateTime? CaregiverSignedAt { get; init; }
    public DateTime? SignedAt { get; init; }
    public bool CanCurrentUserSign { get; init; }
    public bool CanDownloadPdf { get; init; }
    public IReadOnlyList<ContractScheduleSlotResponse> ScheduleSlots { get; init; } = [];
    public DateTime CreatedAt { get; init; }
}

public sealed class CaregiverCareAgreementListResponse
{
    public IReadOnlyList<CaregiverCareAgreementListItemResponse> Items { get; init; } = [];
    public int Total { get; init; }
    public int Page { get; init; }
    public int PageSize { get; init; }
}

public class BookingResponse
{
    public Guid Id { get; init; }
    public Guid CareApplicationId { get; init; }
    public Guid CareRequestId { get; init; }
    public string CareRequestTitle { get; init; } = string.Empty;
    public DateOnly StartDate { get; init; }
    public DateOnly? EndDate { get; init; }
    public int? ContractDuration { get; init; }
    public decimal? AgreedRate { get; init; }
    public int RateType { get; init; }
    public int Status { get; init; }
    public string StatusLabel { get; init; } = string.Empty;
    public string Lifecycle { get; init; } = string.Empty;
    public string LifecycleLabel { get; init; } = string.Empty;
    public DateTime? FamilyConfirmedAt { get; init; }
    public DateTime? CaregiverConfirmedAt { get; init; }
    public DateTime? CaregiverDeclinedAt { get; init; }
    public string? CaregiverDeclineReason { get; init; }
    public DateTime CreatedAt { get; init; }
    public BookingPartyResponse Family { get; init; } = new();
    public BookingPartyResponse Caregiver { get; init; } = new();
    public bool CanFamilyEdit { get; init; }
    public bool CanCaregiverRespond { get; init; }
    public CareAgreementResponse? CareAgreement { get; init; }
}

public sealed class BookingListResponse
{
    public IReadOnlyList<BookingResponse> Items { get; init; } = [];
    public int Total { get; init; }
    public int Page { get; init; }
    public int PageSize { get; init; }
}

public sealed class ApprovedApplicationForBookingResponse
{
    public Guid CareApplicationId { get; init; }
    public Guid CareRequestId { get; init; }
    public string CareRequestTitle { get; init; } = string.Empty;
    public decimal? RateMin { get; init; }
    public decimal? RateMax { get; init; }
    public int RateType { get; init; }
    public bool RateNegotiable { get; init; }
    public BookingPartyResponse Caregiver { get; init; } = new();
}
