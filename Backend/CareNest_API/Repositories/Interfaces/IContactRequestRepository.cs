using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IContactRequestRepository
{
    Task<FamilyProfile?> GetFamilyProfileAsync(Guid userId);
    Task<CaregiverProfile?> GetCaregiverProfileAsync(Guid caregiverProfileId);
    Task<CaregiverProfile?> GetCaregiverProfileAsyncByUserIdAsync(Guid userId);
    Task<ContactRequest?> GetActiveByPairAsync(Guid familyProfileId, Guid caregiverProfileId);
    Task<int> CountSentSinceAsync(Guid familyProfileId, DateTime startUtc);
    Task<ContactRequest?> GetForFamilyAsync(Guid contactRequestId, Guid familyProfileId);
    Task<ContactRequest?> GetForCaregiverAsync(Guid contactRequestId, Guid caregiverProfileId);
    Task<(List<ContactRequest> Items, int Total)> GetForFamilyAsync(Guid familyProfileId, int? status, int skip, int take);
    Task<(List<ContactRequest> Items, int Total)> GetForCaregiverAsync(Guid caregiverProfileId, int? status, int skip, int take);
    void Add(ContactRequest contactRequest);
    Task SaveChangesAsync();
}
