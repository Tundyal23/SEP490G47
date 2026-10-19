namespace CareNest_Web.Models.Family;

public sealed class FamilyApplicationsPage
{
    public Guid CareRequestId { get; set; }
    public string CareRequestTitle { get; set; } = string.Empty;
    public int TotalApplications { get; set; }
    public int PendingApplications { get; set; }
    public List<FamilyApplication> Applications { get; set; } = [];
}

public sealed class FamilyApplication
{
    public Guid Id { get; set; }
    public int Status { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public DateTime AppliedAt { get; set; }
    public string? RejectionReason { get; set; }
    public bool CanReview { get; set; }
    public ApplicantCaregiver Caregiver { get; set; } = new();
}

public sealed class ApplicantCaregiver
{
    public Guid UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public int? YearsOfExperience { get; set; }
    public int VerificationStatus { get; set; }
}
