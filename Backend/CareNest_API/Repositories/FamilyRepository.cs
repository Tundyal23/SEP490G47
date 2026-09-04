using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;
    public class FamilyRepository : IFamilyRepository
{
    private readonly CareNestDbContext _db;

    public FamilyRepository(CareNestDbContext db) => _db = db;

    public async Task<FamilyProfile?> FindByUserIdAsync(Guid userId) =>
        await _db.FamilyProfiles
        .FirstOrDefaultAsync(f => f.UserId == userId && !f.IsDeleted);

    public async Task<FamilyProfile?> FindByUserIdWithUserAsync(Guid userId) =>
        await _db.FamilyProfiles
        .Include(f => f.User)
        .FirstOrDefaultAsync(f => f.UserId == userId && !f.IsDeleted);

    public void Add(FamilyProfile familyProfile) => _db.FamilyProfiles.Add(familyProfile);

    public async Task SaveChangesAsync() => await _db.SaveChangesAsync();
}

