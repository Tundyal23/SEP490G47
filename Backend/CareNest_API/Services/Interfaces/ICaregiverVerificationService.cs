using CareNest_API.DTOs.Verification;

namespace CareNest_API.Services.Interfaces;

public interface ICaregiverVerificationService
{
    Task<CaregiverVerificationPage> GetPageAsync(Guid userId, int? status, int page, int pageSize);
    Task<VerificationRequestResponse> GetDetailAsync(Guid userId, Guid requestId);
    Task<string> GetDocumentUrlAsync(Guid userId, Guid requestId, Guid documentId);
    Task<List<VerificationRequestResponse>> GetMyRequestsAsync(Guid caregiverUserId);
    Task<VerificationRequestResponse> CreateIdentityDraftAsync(Guid caregiverUserId);
    Task<VerificationRequestResponse> CreateHealthCertificateDraftAsync(Guid caregiverUserId);
    Task<VerificationRequestResponse> CreateCertificateDraftAsync(Guid caregiverUserId, CreateCertificateVerificationRequest request);
    Task<VerificationDocumentResponse> UploadDocumentAsync(Guid caregiverUserId, Guid requestId, UploadVerificationDocumentRequest request, CancellationToken cancellationToken);
    Task SubmitAsync(Guid caregiverUserId, Guid requestId);
    Task DeleteDocumentAsync(Guid caregiverUserId, Guid requestId, Guid documentId);
}
