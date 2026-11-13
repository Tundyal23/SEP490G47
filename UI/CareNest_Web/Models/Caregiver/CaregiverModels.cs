namespace CareNest_Web.Models.Caregiver;

public sealed class CareRequestDiscoveryPage
{
    public IReadOnlyList<DiscoverCareRequest> Items { get; init; } = [];
    public int Page { get; init; } = 1;
    public int TotalPages { get; init; }
    public int TotalCount { get; init; }
    public string? Search { get; init; }
    public string? City { get; init; }
    public string? Error { get; init; }
}

public sealed class DiscoveryResponse
{
    public List<DiscoverCareRequest> Items { get; set; } = [];
    public int Page { get; set; }
    public int TotalPages { get; set; }
    public int TotalCount { get; set; }
}

public sealed class DiscoverCareRequest
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public int CareType { get; set; }
    public decimal? RateMin { get; set; }
    public decimal? RateMax { get; set; }
    public bool RateNegotiable { get; set; }
    public int NumberOfElders { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
    public DateTime? PublishedAt { get; set; }
    public DateTime? ExpiresAt { get; set; }
    public List<DiscoverySkill> Requirements { get; set; } = [];
    public List<DiscoverySchedule> Schedule { get; set; } = [];
    public Guid? ApplicationId { get; set; }
    public string? ApplicationStatusLabel { get; set; }
    public bool CanApply { get; set; }
    public bool IsFavorite { get; set; }
}

public sealed class DiscoverySkill
{
    public string Name { get; set; } = string.Empty;
    public bool IsRequired { get; set; }
}

public sealed class DiscoverySchedule
{
    public int DayOfWeek { get; set; }
    public int TimeSlot { get; set; }
}

public sealed class CaregiverApplication
{
    public Guid Id { get; set; }
    public Guid CareRequestId { get; set; }
    public string CareRequestTitle { get; set; } = string.Empty;
    public string FamilyName { get; set; } = string.Empty;
    public string? City { get; set; }
    public string? District { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public bool CanWithdraw { get; set; }
    public DateTime AppliedAt { get; set; }
}

public sealed class CaregiverDashboard
{
    public CaregiverDashboardProfile Profile { get; set; } = new();
    public CaregiverDashboardApplications Applications { get; set; } = new();
    public CaregiverDashboardBookings Bookings { get; set; } = new();
    public CaregiverDashboardTasks CareTasks { get; set; } = new();
}

public sealed class CaregiverDashboardProfile
{
    public int ProfileCompleteness { get; set; }
    public bool NeedsVerification { get; set; }
}
public sealed class CaregiverDashboardApplications
{
    public int Total { get; set; }
    public int Pending { get; set; }
    public int Approved { get; set; }
}
public sealed class CaregiverDashboardBookings
{
    public int Upcoming { get; set; }
    public int Active { get; set; }
}
public sealed class CaregiverDashboardTasks
{
    public int Pending { get; set; }
    public int Overdue { get; set; }
}

public sealed class CaregiverProfile
{
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string? Email { get; set; }
    public string? PhoneNumber { get; set; }
    public string? AvatarUrl { get; set; }
    public DateOnly? DateOfBirth { get; set; }
    public int? Gender { get; set; }
    public string? Address { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Ward { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
    public string? Bio { get; set; }
    public int? YearsOfExperience { get; set; }
    public int? EducationLevel { get; set; }
    public decimal? ExpectedSalaryMin { get; set; }
    public decimal? ExpectedSalaryMax { get; set; }
    public int? MaxTravelDistance { get; set; }
    public string? VerificationStatus { get; set; }
    public bool HasHealthCertificate { get; set; }
    public List<CaregiverProfileSkill> Skills { get; set; } = [];
    public List<CaregiverAvailability> Availabilities { get; set; } = [];
    public List<CaregiverCertificate> Certificates { get; set; } = [];
}

public sealed class CaregiverCertificate
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? IssuingOrganization { get; set; }
    public int VerificationStatus { get; set; }
}

public sealed class VerificationRequest
{
    public Guid Id { get; set; }
    public int RequestType { get; set; }
    public int Status { get; set; }
    public string? CertificateName { get; set; }
    public string? RejectionReason { get; set; }
    public DateTime CreatedAt { get; set; }
    public List<CareNest_Web.Models.Moderator.VerificationDocument> Documents { get; set; } = [];
}

public sealed class CaregiverVerificationPage
{
    public List<VerificationRequest> Requests { get; set; } = [];
    public List<CaregiverCertificate> Certificates { get; set; } = [];
    public string? Error { get; set; }
}

public sealed class CaregiverProfileSkill
{
    public Guid SkillId { get; set; }
    public string? SkillName { get; set; }
    public int? ProficiencyLevel { get; set; }
}

public sealed class CaregiverAvailability
{
    public int DayOfWeek { get; set; }
    public int TimeSlot { get; set; }
    public bool IsAvailable { get; set; }
}

public sealed class CaregiverProfileForm
{
    [System.ComponentModel.DataAnnotations.Required]
    public string FirstName { get; set; } = string.Empty;
    [System.ComponentModel.DataAnnotations.Required]
    public string LastName { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
    public DateOnly? DateOfBirth { get; set; }
    public int? Gender { get; set; }
    public string? Address { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Ward { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
    public string? Bio { get; set; }
    public int? YearsOfExperience { get; set; }
    public int? EducationLevel { get; set; }
    public decimal? ExpectedSalaryMin { get; set; }
    public decimal? ExpectedSalaryMax { get; set; }
    public int? MaxTravelDistance { get; set; }

    public static CaregiverProfileForm From(CaregiverProfile profile) => new()
    {
        FirstName = profile.FirstName, LastName = profile.LastName, PhoneNumber = profile.PhoneNumber,
        DateOfBirth = profile.DateOfBirth, Gender = profile.Gender,
        Address = profile.Address, City = profile.City, District = profile.District, Ward = profile.Ward,
        Latitude = profile.Latitude, Longitude = profile.Longitude, Bio = profile.Bio,
        YearsOfExperience = profile.YearsOfExperience, EducationLevel = profile.EducationLevel,
        ExpectedSalaryMin = profile.ExpectedSalaryMin, ExpectedSalaryMax = profile.ExpectedSalaryMax,
        MaxTravelDistance = profile.MaxTravelDistance
    };
}

public sealed class CaregiverSkillOption
{
    public Guid SkillId { get; set; }
    public string SkillName { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public bool Selected { get; set; }
    public int? ProficiencyLevel { get; set; }
}

public sealed class CaregiverSkillsForm
{
    public List<CaregiverSkillOption> Skills { get; set; } = [];
}

public sealed class DayAvailabilityForm
{
    public int DayOfWeek { get; set; }
    public bool Morning { get; set; }
    public bool Afternoon { get; set; }
    public bool Evening { get; set; }
    public bool Night { get; set; }
}

public sealed class CaregiverScheduleForm
{
    public List<DayAvailabilityForm> Availability { get; set; } = [];
}
