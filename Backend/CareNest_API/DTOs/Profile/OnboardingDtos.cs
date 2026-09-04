using CareNest_API.Enums;

namespace CareNest_API.DTOs.Profile;
public class OnboardingStatusDto
{
    public bool RequiresOnboarding { get; set; }
    public string Role { get; set; } = string.Empty;
    public string NextStep { get; set; } = "Completed";
}

public class UpdateCaregiverProfileRequest
{
    public string? Bio { get; set; }
    public int? YearsOfExperience { get; set; }
    public EducationLevel? EducationLevel { get; set; }
    public decimal? ExpectedRateMin { get; set; }
    public decimal? ExpectedRateMax { get; set; }
    public int? MaxTravelDistance { get; set; }
}

public class CaregiverSkillSelectionDto
{
    public Guid SkillId { get; set; }
    public ProficiencyLevel? ProficiencyLevel { get; set; }
}

public class SkillSelectionDto
{
    public Guid SkillId { get; set; }
    public string SkillName { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
}

public class UpdateCaregiverSkillsRequest
{
    public List<CaregiverSkillSelectionDto> Skills { get; set; } = new();
}

public class DayAvailabilityDto
{
    public int DayOfWeek { get; set; } // 0-6
    public bool Morning { get; set; }
    public bool Afternoon { get; set; }
    public bool Evening { get; set; }
    public bool Night { get; set; }
}

public class UpdateCaregiverAvailabilityRequest
{
    public List<DayAvailabilityDto> Availability { get; set; } = new();
}