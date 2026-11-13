namespace CareNest_Web.Models.Family;

public sealed class CaregiverSearchPage
{
    public IReadOnlyList<CaregiverSearchItem> Items { get; init; } = [];
    public int TotalCount { get; init; }
    public int Page { get; init; } = 1;
    public string? Keyword { get; init; }
    public string? City { get; init; }
    public string? Error { get; init; }
}
public sealed class CaregiverSearchResponse
{
    public List<CaregiverSearchItem> Items { get; set; } = [];
    public int TotalCount { get; set; }
    public int Page { get; set; }
}
public sealed class CaregiverSearchItem
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public bool IsFavorite { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public string? Bio { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public double? Latitude { get; set; }
    public double? Longitude { get; set; }
    public int? Age { get; set; }
    public int? YearsOfExperience { get; set; }
    public decimal? ExpectedSalaryMin { get; set; }
    public decimal? ExpectedSalaryMax { get; set; }
    public decimal? AverageRating { get; set; }
    public int VerificationStatus { get; set; }
    public string VerificationStatusLabel { get; set; } = string.Empty;
    public List<CaregiverSearchSkill> Skills { get; set; } = [];
}
public sealed class CaregiverSearchSkill
{
    public string SkillName { get; set; } = string.Empty;
}
public sealed class ContactRequestPage
{
    public IReadOnlyList<ContactRequestItem> Items { get; set; } = [];
    public int Total { get; set; }
    public string? Error { get; set; }
    public bool IsFamily { get; set; }
}
public sealed class ContactRequestItem
{
    public Guid Id { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public string? Message { get; set; }
    public string? ResponseMessage { get; set; }
    public DateTime CreatedAt { get; set; }
    public bool CanCancel { get; set; }
    public bool CanRespond { get; set; }
    public ContactParty Family { get; set; } = new();
    public ContactParty Caregiver { get; set; } = new();
}
public sealed class ContactParty
{
    public Guid ProfileId { get; set; }
    public string FullName { get; set; } = string.Empty;
}
