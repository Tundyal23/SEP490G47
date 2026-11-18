using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.CareRequest;

public sealed class ModerateCareRequestRequest
{
    [Required]
    [Range(1, 2)]
    public int Action { get; set; }

    [StringLength(500)]
    public string? Note { get; set; }
}

public sealed class RestrictReportedCareRequestRequest
{
    [Range(1, 2, ErrorMessage = "Hành động phải là 1 (Ẩn) hoặc 2 (Khóa).")]
    public int Action { get; set; }

    [Required(ErrorMessage = "Vui lòng nhập lý do xử lý bài đăng.")]
    [StringLength(500, MinimumLength = 5, ErrorMessage = "Lý do phải từ 5 đến 500 ký tự.")]
    public string Reason { get; set; } = string.Empty;
}

public sealed class BackfillCareCoordinatesRequest
{
    public bool DryRun { get; set; } = true;

    [Range(1, 1000)]
    public int MaxItems { get; set; } = 200;

    [Range(0, 5000)]
    public int DelayMs { get; set; } = 1100;

    public DateTime? CreatedBeforeUtc { get; set; }
    public bool ForceGeocode { get; set; }
}

public sealed class BackfillCareCoordinatesResult
{
    public bool DryRun { get; set; }
    public int ScannedCount { get; set; }
    public int CandidateCount { get; set; }
    public int UpdatedCount { get; set; }
    public int GeocodedCount { get; set; }
    public int SwappedCount { get; set; }
    public int FailedCount { get; set; }
    public IReadOnlyList<BackfillCareCoordinateItemResult> Items { get; set; } = [];
}

public sealed class BackfillCareCoordinateItemResult
{
    public Guid CareRequestId { get; set; }
    public string Title { get; set; } = string.Empty;
    public decimal? OldLatitude { get; set; }
    public decimal? OldLongitude { get; set; }
    public decimal? NewLatitude { get; set; }
    public decimal? NewLongitude { get; set; }
    public string Action { get; set; } = string.Empty;
    public string Message { get; set; } = string.Empty;
}

public sealed class ModeratorCareRequestResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public string FamilyName { get; set; } = string.Empty;
    public Guid FamilyUserId { get; set; }
    public string FamilyEmail { get; set; } = string.Empty;
    public string? FamilyPhoneNumber { get; set; }
    public int CareType { get; set; }
    public decimal? RateMin { get; set; }
    public decimal? RateMax { get; set; }
    public int RateType { get; set; }
    public bool RateNegotiable { get; set; }
    public int? NumberOfElders { get; set; }
    public int? MinCaregiverAge { get; set; }
    public int? MaxCaregiverAge { get; set; }
    public int Status { get; set; }
    public int ModerationStatus { get; set; }
    public bool IsDeleted { get; set; }
    public string? ModerationNote { get; set; }
    public string? ModeratedByName { get; set; }
    public DateTime? ModeratedAt { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Location { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? PublishedAt { get; set; }
    public DateTime? ExpiresAt { get; set; }
    public int ApplicationCount { get; set; }
    public List<CareRequestSkillResponse> Requirements { get; set; } = [];
    public List<CareRequestScheduleSlotResponse> ScheduleSlots { get; set; } = [];
    public string? ElderCharacteristic { get; set; }
    public byte? ElderCareLevel { get; set; }
    public string? ElderSpecialNeeds { get; set; }
    public string? ElderNotes { get; set; }
}
