namespace CareNest_Web.Models.Moderator;

public sealed class ModeratorDashboard
{
    public ModeratorUserStats UserStats { get; set; } = new();
    public ModeratorQueue ModerationQueue { get; set; } = new();
}
public sealed class ModeratorUserStats
{
    public int TotalUsers { get; set; }
    public int TotalFamilies { get; set; }
    public int TotalCaregivers { get; set; }
}
public sealed class ModeratorQueue
{
    public int PendingCareRequests { get; set; }
    public int PendingVerifications { get; set; }
    public int PendingReports { get; set; }
}
public sealed class PagedModeratorItems<T>
{
    public List<T> Items { get; set; } = [];
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
}
public sealed class ModeratorCareRequest
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public string FamilyName { get; set; } = string.Empty;
    public int Status { get; set; }
    public int ModerationStatus { get; set; }
    public string? ModerationNote { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Location { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
    public DateTime CreatedAt { get; set; }
    public int ApplicationCount { get; set; }
}
public sealed class ModeratorVerification
{
    public Guid Id { get; set; }
    public int RequestType { get; set; }
    public int Status { get; set; }
    public string CaregiverName { get; set; } = string.Empty;
    public string CaregiverEmail { get; set; } = string.Empty;
    public string? CertificateName { get; set; }
    public string? RejectionReason { get; set; }
    public DateTime CreatedAt { get; set; }
    public List<VerificationDocument> Documents { get; set; } = [];
}
public sealed class VerificationDocument
{
    public string FileName { get; set; } = string.Empty;
    public string? DocumentUrl { get; set; }
    public int DocumentType { get; set; }
    public DateTime? ExpiryDate { get; set; }
}

public sealed class ModeratorReport
{
    public Guid Id { get; set; }
    public string ReporterName { get; set; } = string.Empty;
    public string ReporterEmail { get; set; } = string.Empty;
    public Guid ReportedEntityId { get; set; }
    public string ReportedEntityType { get; set; } = string.Empty;
    public string Reason { get; set; } = string.Empty;
    public string? Evidence { get; set; }
    public string? EvidenceText { get; set; }
    public List<ReportEvidenceMedia> EvidenceMedia { get; set; } = [];
    public int Status { get; set; }
    public int Severity { get; set; }
    public string? Resolution { get; set; }
    public string? ActionTaken { get; set; }
    public DateTime CreatedAt { get; set; }
    public bool IsDeleted { get; set; }
}

public sealed class ReportEvidenceMedia
{
    public string Url { get; set; } = string.Empty;
    public string ContentType { get; set; } = string.Empty;
}
