using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface ICareApplicationRepository
{
    Task<T> WithCaregiverApplicationLockAsync<T>(Guid caregiverUserId, Func<Task<T>> operation);
    Task<CaregiverProfile?> GetCaregiverProfileWithUserAsync(Guid userId);
    Task<Guid?> GetCaregiverProfileIdByUserIdAsync(Guid userId);
    Task<Guid?> GetFamilyProfileIdByUserIdAsync(Guid userId);
    Task<bool> HasApprovedCertificateAsync(Guid caregiverProfileId, DateOnly today);
    Task<bool> HasApprovedHealthCertificateAsync(Guid caregiverProfileId, DateTime todayUtc);
    Task<CareRequest?> GetCareRequestForApplyAsync(Guid careRequestId);
    Task<CareRequest?> GetCareRequestForFamilyAsync(Guid careRequestId, Guid familyProfileId);
    Task<CareApplication?> GetExistingApplicationAsync(Guid careRequestId, Guid caregiverProfileId);
    Task<int> CountMonthlyApplicationsAsync(Guid caregiverProfileId, DateTime startOfMonth);
    void AddApplication(CareApplication application);
    Task<(List<CareApplication> Items, int Total)> GetPagedApplicationsForCaregiverAsync(
        Guid caregiverProfileId,
        int? status,
        string? search,
        int skip,
        int take);
    Task<CareApplication?> GetApplicationForWithdrawAsync(Guid applicationId, Guid caregiverProfileId);
    Task<CareApplication?> GetApplicationForReviewAsync(Guid applicationId);
    Task<List<CareApplication>> GetApplicationsByCareRequestAsync(Guid careRequestId, int? status);
    Task<bool> HasApprovedApplicationForFamilyAsync(Guid familyProfileId, Guid caregiverUserId);
    Task SaveChangesAsync();
}
