namespace CareNest_API.DTOs.CareRequest;

public sealed class CareRequestResponse
{
    public Guid Id { get; set; }
    public Guid FamilyProfileId { get; set; }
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
    public DateTime? PublishedAt { get; set; }
    public DateTime? ExpiresAt { get; set; }
    public DateTime? ClosedAt { get; set; }
    public DateTime CreatedAt { get; set; }
    public int ApplicationCount { get; set; }
    public List<CareRequestSkillResponse> Requirements { get; set; } = [];
    public List<CareRequestScheduleSlotResponse> ScheduleSlots { get; set; } = [];
}

public sealed class CareRequestSkillResponse
{
    public Guid SkillId { get; set; }
    public string SkillName { get; set; } = string.Empty;
    public bool IsRequired { get; set; }
    public int? MinProficiencyLevel { get; set; }
}

public sealed class CareRequestScheduleSlotResponse
{
    public int DayOfWeek { get; set; }
    public int TimeSlot { get; set; }
    public bool IsRequired { get; set; }
}
