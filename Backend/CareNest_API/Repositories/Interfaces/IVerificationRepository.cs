using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IVerificationRepository
{
    Task<CaregiverProfile?> GetCaregiverProfileByUserIdAsync(Guid userId);
    Task<CaregiverCertificate?> GetCertificateForCaregiverAsync(Guid certificateId, Guid caregiverProfileId);
    Task<bool> HasOpenRequestAsync(Guid caregiverProfileId, int requestType, Guid? caregiverCertificateId = null);
    Task<bool> HasApprovedHealthCertificateAsync(Guid caregiverProfileId, DateTime todayUtc);
    Task<VerificationRequest?> GetRequestForCaregiverAsync(Guid requestId, Guid caregiverProfileId);
    Task<VerificationRequest?> GetRequestForModeratorAsync(Guid requestId);
    Task<List<VerificationRequest>> GetHistoryForCaregiverAsync(Guid caregiverProfileId);
    Task<(List<VerificationRequest> Items, int TotalCount)> GetModeratorListAsync(int? status, int? requestType, string? search, int page, int pageSize);
    Task<(List<VerificationRequest> Items, int TotalCount)> GetCaregiverPageAsync(Guid profileId, int? status, int page, int pageSize);
    void AddRequest(VerificationRequest request);
    void AddCertificate(CaregiverCertificate certificate);
    void AddDocument(VerificationDocument document);
    void UpdateDocument(VerificationDocument document);
    Task SaveChangesAsync();
}
