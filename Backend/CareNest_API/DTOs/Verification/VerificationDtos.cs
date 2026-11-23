using CareNest_API.Enums;
using Microsoft.AspNetCore.Http;

namespace CareNest_API.DTOs.Verification;

public sealed class CreateCertificateVerificationRequest
{
    public Guid? CaregiverCertificateId { get; set; }
    public string? Name { get; set; }
    public string? IssuingOrganization { get; set; }
    public DateOnly? IssueDate { get; set; }
    public DateOnly? ExpiryDate { get; set; }
}

public sealed class UploadVerificationDocumentRequest
{
    public VerificationDocumentType DocumentType { get; set; }
    public IFormFile File { get; set; } = null!;
    public DateTime? ExpiryDate { get; set; }
    public DateTime? IssueDate { get; set; }
}

public sealed class RejectVerificationRequest
{
    public string Reason { get; set; } = string.Empty;
}

public sealed class VerificationDocumentResponse
{
    public Guid Id { get; set; }
    public VerificationDocumentType DocumentType { get; set; }
    public string FileName { get; set; } = string.Empty;
    public int? FileSize { get; set; }
    public DateTime? ExpiryDate { get; set; }
    public string? DocumentUrl { get; set; }
    public DateTime CreatedAt { get; set; }
}

public sealed record CaregiverVerificationPage(List<VerificationRequestResponse> Items, int TotalCount, int Page, int PageSize);

public class VerificationRequestResponse
{
    public string? ReviewerName { get; set; }
    public Guid Id { get; set; }
    public VerificationRequestType RequestType { get; set; }
    public CaregiverVerificationRequestStatus Status { get; set; }
    public Guid? CaregiverCertificateId { get; set; }
    public string? CertificateName { get; set; }
    public string? RejectionReason { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? ReviewedAt { get; set; }
    public List<VerificationDocumentResponse> Documents { get; set; } = [];
}

public sealed class ModeratorVerificationListItemResponse
{
    public Guid Id { get; set; }
    public VerificationRequestType RequestType { get; set; }
    public CaregiverVerificationRequestStatus Status { get; set; }
    public Guid CaregiverProfileId { get; set; }
    public Guid CaregiverUserId { get; set; }
    public string CaregiverName { get; set; } = string.Empty;
    public string CaregiverEmail { get; set; } = string.Empty;
    public string? CertificateName { get; set; }
    public DateTime CreatedAt { get; set; }
}

public sealed class ModeratorVerificationDetailResponse : VerificationRequestResponse
{
    public Guid CaregiverProfileId { get; set; }
    public Guid CaregiverUserId { get; set; }
    public string CaregiverName { get; set; } = string.Empty;
    public string CaregiverEmail { get; set; } = string.Empty;
    public string? CaregiverPhoneNumber { get; set; }
    public string? ReviewedByName { get; set; }
}
