using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;
    public class CaregiverSkillRepository : ICaregiverSkillRepository
{
    private readonly CareNestDbContext _db;

    public CaregiverSkillRepository(CareNestDbContext db) => _db = db;

    public async Task<List<CaregiverSkill>> GetByCaregiverProfileIdAsync(Guid caregiverProfileId) =>
        await _db.CaregiverSkills
            .Include(cs => cs.Skill)
            .Where(cs => cs.CaregiverProfileId == caregiverProfileId && !cs.IsDeleted)
            .ToListAsync();

    public void AddRange(IEnumerable<CaregiverSkill> skills) => _db.CaregiverSkills.AddRange(skills);

    public void RemoveRange(IEnumerable<CaregiverSkill> skills) => _db.CaregiverSkills.RemoveRange(skills);

    public async Task SaveChangesAsync() => await _db.SaveChangesAsync();
}

