using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;
    public interface IElderRepository
    {
    Task<List<ElderProfile>> GetByFamilyProfileIdAsync(Guid familyProfileId);
    Task<ElderProfile?> FindByIdAndFamilyAsync(Guid elderId, Guid familyProfileId);
    void Add(ElderProfile elder);
    void Update(ElderProfile elder);
    void SoftDelete(ElderProfile elder, Guid deletedBy);
    Task SaveChangesAsync();
}

