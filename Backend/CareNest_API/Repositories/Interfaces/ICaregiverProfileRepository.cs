using CareNest_API.DTOs.Caregiver;
using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;
    public interface ICaregiverProfileRepository
    {
    Task<CaregiverProfile?> FindByUserIdAsync(Guid userId);
    Task<CaregiverProfile?> FindByIdWithUserAsync(Guid caregiverProfileId);
    IQueryable<CaregiverProfile> GetSearchQuery();
    Task<(List<CaregiverProfile> Items, int TotalCount)> SearchAsync(
        CaregiverListRequest request,
        IEnumerable<Guid> skillIds);
    Task<CaregiverProfile?> GetDetailAsync(Guid caregiverProfileId);
    void Add(CaregiverProfile profile);
    Task SaveChangesAsync();
}

