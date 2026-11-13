using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IRecommendationRepository
{
    Task<CareRequest?> GetOwnedCareRequestAsync(Guid careRequestId, Guid familyUserId);
    Task<CaregiverProfile?> GetCaregiverProfileAsync(Guid caregiverUserId);
    Task<List<CaregiverProfile>> GetEligibleCaregiversAsync(Guid excludedFamilyUserId);
    Task<List<CareRequest>> GetEligibleCareRequestsAsync(Guid excludedCaregiverUserId);
    Task SaveChangesAsync();
}
