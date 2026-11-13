namespace CareNest_API.DTOs.Profile;
    public class PersonalProfileDto
    {
    public Guid UserId { get; set; }
    public Guid? CaregiverProfileId { get; set; }
    public string Email { get; set; } = null!;
    public string FirstName { get; set; } = null!;
    public string LastName { get; set; } = null!;
    public string? PhoneNumber { get; set; }
    public string? AvatarUrl { get; set; }
    public DateOnly? DateOfBirth { get; set; }
    public int? Age { get; set; }
    public int? Gender { get; set; }
    public string? Address { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Ward { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
    public List<string> Roles { get; set; } = new();

    // Family fields
    public string? FamilyDescription { get; set; }
    public int? NumberOfElders { get; set; }
    public string? SpecialNeeds { get; set; }
    public string? Notes { get; set; }
    public string? Characteristic { get; set; }
    public byte? ElderCareLevel { get; set; }
    public List<ElderProfileDto>? Elders { get; set; }

    // Caregiver fields
    public string? Bio { get; set; }
    public int? YearsOfExperience { get; set; }
    public int? EducationLevel { get; set; }
    public decimal? ExpectedSalaryMin { get; set; }
    public decimal? ExpectedSalaryMax { get; set; }
    public int? MaxTravelDistance { get; set; }
    public int? RateType { get; set; }
    public string? VerificationStatus { get; set; }
    public int? VerificationStatusCode { get; set; }
    public decimal? AverageRating { get; set; }
    public int? TotalReviews { get; set; }
    public List<CaregiverSkillItemDto>? Skills { get; set; }
    public List<CaregiverAvailabilityItemDto>? Availabilities { get; set; }
    public List<CaregiverCertificateItemDto>? Certificates { get; set; }
    public bool HasHealthCertificate { get; set; }


}

    public class CaregiverSkillItemDto
    {
        public Guid SkillId { get; set; }
        public string? SkillName { get; set; }
        public int? ProficiencyLevel { get; set; }
    }

    public class CaregiverAvailabilityItemDto
{
        public int DayOfWeek { get; set; }
        public bool IsAvailable { get; set; }
        public int TimeSlot { get; set; }
    }

public class CaregiverCertificateItemDto
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? IssuingOrganization { get; set; }
    public string? CertificateUrl { get; set; }
    public int VerificationStatus { get; set; }
}

