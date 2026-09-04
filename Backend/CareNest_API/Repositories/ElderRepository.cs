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
            .Where(e => e.FamilyProfileId == familyProfileId)
            .ToListAsync();
    }

    public async Task<ElderProfile?> FindByIdAndFamilyAsync(Guid elderId, Guid familyProfileId) =>
         await _db.ElderProfiles
            .FirstOrDefaultAsync(e => e.Id == elderId && e.FamilyProfileId == familyProfileId);

    public void Add(ElderProfile elder) => _db.ElderProfiles.Add(elder);

    public void Update(ElderProfile elder) => _db.ElderProfiles.Update(elder);

    public async Task SaveChangesAsync() => await _db.SaveChangesAsync();
}

