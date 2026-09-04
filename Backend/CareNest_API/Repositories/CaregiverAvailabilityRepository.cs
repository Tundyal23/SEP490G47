using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;
    public class CaregiverAvailabilityRepository : ICaregiverAvailabilityRepository
    {
    private readonly CareNestDbContext _db;

    public CaregiverAvailabilityRepository(CareNestDbContext db) => _db = db;

    public async Task<List<CaregiverAvailability>> GetByCaregiverProfileIdAsync(Guid caregiverProfileId) =>
        await _db.CaregiverAvailabilities
            .Where(ca => ca.CaregiverProfileId == caregiverProfileId && !ca.IsDeleted)
            .ToListAsync();
    
    public void AddRange(IEnumerable<CaregiverAvailability> items) => _db.CaregiverAvailabilities.AddRange(items);

    public void RemoveRange(IEnumerable<CaregiverAvailability> items) => _db.CaregiverAvailabilities.RemoveRange(items);

    public async Task SaveChangesAsync() => await _db.SaveChangesAsync();
}

