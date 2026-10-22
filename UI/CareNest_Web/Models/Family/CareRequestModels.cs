using System.ComponentModel.DataAnnotations;

namespace CareNest_Web.Models.Family;

public sealed class CareRequestDto
{
    public Guid Id { get; set; }
    public Guid? ElderProfileId { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public int CareType { get; set; }
    public decimal? RateMin { get; set; }
    public decimal? RateMax { get; set; }
    public int RateType { get; set; }
    public bool RateNegotiable { get; set; }
    public int? NumberOfElders { get; set; }
    public string? Location { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
    public int? MinCaregiverAge { get; set; }
    public int? MaxCaregiverAge { get; set; }
    public int Status { get; set; }
    public int ModerationStatus { get; set; }
    public string? ModerationNote { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? PublishedAt { get; set; }
    public DateTime? ExpiresAt { get; set; }
    public int ApplicationCount { get; set; }
    public List<CareRequestSkillDto> Requirements { get; set; } = [];
    public List<CareRequestScheduleDto> ScheduleSlots { get; set; } = [];
}

public sealed class CareRequestSkillDto
{
    public Guid SkillId { get; set; }
    public string SkillName { get; set; } = string.Empty;
    public bool IsRequired { get; set; }
    public int? MinProficiencyLevel { get; set; }
}

public sealed class CareRequestScheduleDto
{
    public int DayOfWeek { get; set; }
    public int TimeSlot { get; set; }
    public bool IsRequired { get; set; }
}

public sealed class CareRequestPrefillDto
{
    public List<CareRequestElderOption> Elders { get; set; } = [];
    public List<CareRequestSkillOption> Skills { get; set; } = [];
}

public sealed class CareRequestElderOption
{
    public Guid Id { get; set; }
    public string? Characteristic { get; set; }
    public string? SpecialNeeds { get; set; }
    public byte? ElderCareLevel { get; set; }
}

public sealed class CareRequestSkillOption
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
}

public sealed class CareRequestListViewModel
{
    public IReadOnlyList<CareRequestDto> Items { get; init; } = [];
    public string? Error { get; init; }
    public string? Search { get; init; }
    public string? Filter { get; init; }
    public int TotalCount { get; init; }
    public int PendingCount { get; init; }
    public int ApprovedCount { get; init; }
}

public sealed class CareRequestForm : IValidatableObject
{
    [Required(ErrorMessage = "Vui lòng nhập tiêu đề.")]
    [StringLength(200, MinimumLength = 5, ErrorMessage = "Tiêu đề phải từ 5 đến 200 ký tự.")]
    public string Title { get; set; } = string.Empty;
    [Required(ErrorMessage = "Vui lòng nhập mô tả.")]
    [StringLength(3000, MinimumLength = 10, ErrorMessage = "Mô tả phải từ 10 đến 3000 ký tự.")]
    public string Description { get; set; } = string.Empty;
    [Range(1, 10)] public int CareType { get; set; } = 1;
    [Range(0, double.MaxValue)] public decimal? RateMin { get; set; }
    [Range(0, double.MaxValue)] public decimal? RateMax { get; set; }
    [Range(0, 5)] public int RateType { get; set; }
    public bool RateNegotiable { get; set; }
    [Range(1, 20)] public int? NumberOfElders { get; set; } = 1;
    public Guid ElderProfileId { get; set; }
    [StringLength(300)] public string? Location { get; set; }
    [StringLength(100)] public string? City { get; set; }
    [StringLength(100)] public string? District { get; set; }
    [Range(7, 24)] public decimal? Latitude { get; set; }
    [Range(101, 111)] public decimal? Longitude { get; set; }
    [Range(18, 80)] public int? MinCaregiverAge { get; set; }
    [Range(18, 80)] public int? MaxCaregiverAge { get; set; }
    [Range(1, 2)] public int Status { get; set; } = 1;
    public List<CareRequestElderOption> Elders { get; set; } = [];
    public List<SkillSelection> Skills { get; set; } = [];
    public List<ScheduleSelection> Schedule { get; set; } = [];

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        if (ElderProfileId == Guid.Empty)
            yield return new ValidationResult("Vui lòng chọn người cao tuổi.", [nameof(ElderProfileId)]);
        if (!RateNegotiable && (!RateMin.HasValue || !RateMax.HasValue))
            yield return new ValidationResult("Nhập khoảng giá hoặc chọn thương lượng.", [nameof(RateMin)]);
        if (RateMin > RateMax)
            yield return new ValidationResult("Giá thấp nhất không được lớn hơn giá cao nhất.", [nameof(RateMax)]);
        if (MinCaregiverAge > MaxCaregiverAge)
            yield return new ValidationResult("Tuổi tối thiểu không được lớn hơn tuổi tối đa.", [nameof(MaxCaregiverAge)]);
        if (Latitude.HasValue != Longitude.HasValue)
            yield return new ValidationResult("Vui lòng chọn đầy đủ kinh độ và vĩ độ.", [nameof(Latitude), nameof(Longitude)]);
        if (Skills.Count(skill => skill.Selected) > 20)
            yield return new ValidationResult("Chọn tối đa 20 kỹ năng.", [nameof(Skills)]);
    }

    public CareRequestPayload ToPayload() => new()
    {
        Title = Title.Trim(), Description = Description.Trim(), CareType = CareType,
        RateMin = RateMin, RateMax = RateMax, RateType = RateType,
        RateNegotiable = RateNegotiable, NumberOfElders = NumberOfElders,
        ElderProfileId = ElderProfileId, Location = Location, City = City, District = District,
        Latitude = Latitude, Longitude = Longitude,
        MinCaregiverAge = MinCaregiverAge, MaxCaregiverAge = MaxCaregiverAge, Status = Status,
        Requirements = Skills.Where(skill => skill.Selected).Select(skill => new CareRequirementPayload
        {
            SkillId = skill.SkillId, IsRequired = skill.IsRequired,
            MinProficiencyLevel = skill.MinProficiencyLevel
        }).ToList(),
        ScheduleSlots = Schedule.Where(slot => slot.Selected).Select(slot => new CareSchedulePayload
        {
            DayOfWeek = slot.DayOfWeek, TimeSlot = slot.TimeSlot, IsRequired = slot.IsRequired
        }).ToList()
    };
}

public sealed class SkillSelection
{
    public Guid SkillId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public bool Selected { get; set; }
    public bool IsRequired { get; set; } = true;
    [Range(1, 3)] public int? MinProficiencyLevel { get; set; }
}

public sealed class ScheduleSelection
{
    [Range(0, 6)] public int DayOfWeek { get; set; }
    [Range(0, 3)] public int TimeSlot { get; set; }
    public bool Selected { get; set; }
    public bool IsRequired { get; set; } = true;
}

public sealed class CareRequestPayload
{
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public int CareType { get; set; }
    public decimal? RateMin { get; set; }
    public decimal? RateMax { get; set; }
    public int RateType { get; set; }
    public bool RateNegotiable { get; set; }
    public int? NumberOfElders { get; set; }
    public Guid ElderProfileId { get; set; }
    public string? Location { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
    public int? MinCaregiverAge { get; set; }
    public int? MaxCaregiverAge { get; set; }
    public int Status { get; set; }
    public List<CareRequirementPayload> Requirements { get; set; } = [];
    public List<CareSchedulePayload> ScheduleSlots { get; set; } = [];
}

public sealed class CareRequirementPayload
{
    public Guid SkillId { get; set; }
    public bool IsRequired { get; set; }
    public int? MinProficiencyLevel { get; set; }
}

public sealed class CareSchedulePayload
{
    public int DayOfWeek { get; set; }
    public int TimeSlot { get; set; }
    public bool IsRequired { get; set; }
}

public sealed class CreatedCareRequestDto { public Guid Id { get; set; } }

public static class CareRequestLabels
{
    public static string Moderation(int value) => value switch
    {
        0 => "Chờ duyệt", 1 => "Bị từ chối", 2 => "Đã duyệt", _ => $"Mã {value}"
    };
    public static string Visibility(int value) => value switch
    {
        1 => "Hiển thị", 2 => "Ẩn", 3 => "Hết hạn", _ => $"Mã {value}"
    };
    public static string ElderLevel(byte? value) => value switch
    {
        0 => "Cơ bản", 1 => "Trung bình", 2 => "Nâng cao", 3 => "Đặc biệt", _ => "Chưa chọn"
    };
    public static string Day(int value) => value switch
    {
        0 => "Chủ nhật", 1 => "Thứ hai", 2 => "Thứ ba", 3 => "Thứ tư",
        4 => "Thứ năm", 5 => "Thứ sáu", 6 => "Thứ bảy", _ => $"Ngày {value}"
    };
    public static string TimeSlot(int value) => value switch
    {
        0 => "Sáng", 1 => "Chiều", 2 => "Tối", 3 => "Đêm", _ => $"Ca {value}"
    };
}
