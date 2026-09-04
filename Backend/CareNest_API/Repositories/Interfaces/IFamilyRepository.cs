using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces
{
    public interface IFamilyRepository
    {
        Task<FamilyProfile?> FindByUserIdAsync(Guid userId);
        Task<FamilyProfile?> FindByUserIdWithUserAsync(Guid userId);
        void Add(FamilyProfile familyProfile);
        Task SaveChangesAsync();
    }
}
