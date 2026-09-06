using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;
public class ElderRepository : IElderRepository
{
    private readonly CareNestDbContext _db;

    public ElderRepository(CareNestDbContext db) => _db = db;

    public async Task<List<ElderProfile>> GetByFamilyProfileIdAsync(Guid familyProfileId)
    {
        return await _db.ElderProfiles
            .Where(e => e.FamilyProfileId == familyProfileId && !e.IsDeleted)
            .ToListAsync();
    }

    public async Task<ElderProfile?> FindByIdAndFamilyAsync(Guid elderId, Guid familyProfileId) =>
         await _db.ElderProfiles
            .FirstOrDefaultAsync(e => e.Id == elderId && e.FamilyProfileId == familyProfileId && !e.IsDeleted);

    public void Add(ElderProfile elder) => _db.ElderProfiles.Add(elder);

    public void Update(ElderProfile elder) => _db.ElderProfiles.Update(elder);

    public void SoftDelete(ElderProfile elder, Guid deletedBy)
    {
        elder.IsDeleted = true;
        elder.UpdatedAt = DateTime.UtcNow;
        elder.UpdatedBy = deletedBy;
    }

    public async Task SaveChangesAsync() => await _db.SaveChangesAsync();
}

