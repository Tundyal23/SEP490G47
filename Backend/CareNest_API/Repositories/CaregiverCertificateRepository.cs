using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;
    public class CaregiverCertificateRepository : ICaregiverCertificateRepository
{
    private readonly CareNestDbContext _db;

    public CaregiverCertificateRepository(CareNestDbContext db) => _db = db;

    public async Task<List<CaregiverCertificate>> GetByCaregiverProfileIdAsync(Guid caregiverProfileId) =>
        await _db.CaregiverCertificates
            .Where(c => c.CaregiverProfileId == caregiverProfileId && !c.IsDeleted)
            .OrderByDescending(c => c.IssueDate)
            .ToListAsync();

    public void Add(CaregiverCertificate certificate) => _db.CaregiverCertificates.Add(certificate);

    public async Task SaveChangesAsync() => await _db.SaveChangesAsync();
}

