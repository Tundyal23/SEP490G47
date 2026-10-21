using CareNest_API.DTOs.Verification;

namespace CareNest_API.Services.Interfaces;

public interface ICaregiverVerificationService
{
    Task<List<VerificationRequestResponse>> GetMyRequestsAsync(Guid caregiverUserId);
    Task<VerificationRequestResponse> CreateIdentityDraftAsync(Guid caregiverUserId);
    Task<VerificationRequestResponse> CreateHealthCertificateDraftAsync(Guid caregiverUserId);
    Task<VerificationRequestResponse> CreateCertificateDraftAsync(Guid caregiverUserId, CreateCertificateVerificationRequest request);
    Task<VerificationDocumentResponse> UploadDocumentAsync(Guid caregiverUserId, Guid requestId, UploadVerificationDocumentRequest request, CancellationToken cancellationToken);
    Task SubmitAsync(Guid caregiverUserId, Guid requestId);
    Task DeleteDocumentAsync(Guid caregiverUserId, Guid requestId, Guid documentId);
}
