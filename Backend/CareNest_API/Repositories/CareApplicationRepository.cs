using CareNest_API.Data;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public class CareApplicationRepository : ICareApplicationRepository
{
    private readonly CareNestDbContext _db;

    public CareApplicationRepository(CareNestDbContext db) => _db = db;

    public Task<CaregiverProfile?> GetCaregiverProfileWithUserAsync(Guid userId) =>
        _db.CaregiverProfiles
            .Include(profile => profile.User)
            .FirstOrDefaultAsync(profile => profile.UserId == userId && !profile.IsDeleted);

    public Task<Guid?> GetCaregiverProfileIdByUserIdAsync(Guid userId) =>
        _db.CaregiverProfiles
            .Where(profile => profile.UserId == userId && !profile.IsDeleted)
            .Select(profile => (Guid?)profile.Id)
            .FirstOrDefaultAsync();

    public Task<Guid?> GetFamilyProfileIdByUserIdAsync(Guid userId) =>
        _db.FamilyProfiles
            .Where(profile => profile.UserId == userId && !profile.IsDeleted)
            .Select(profile => (Guid?)profile.Id)
            .FirstOrDefaultAsync();

    public Task<bool> HasApprovedCertificateAsync(Guid caregiverProfileId, DateOnly today) =>
        _db.CaregiverCertificates.AnyAsync(certificate =>
            certificate.CaregiverProfileId == caregiverProfileId &&
            !certificate.IsDeleted &&
            certificate.VerificationStatus == 2 &&
            (!certificate.ExpiryDate.HasValue || certificate.ExpiryDate.Value >= today));

    public Task<bool> HasApprovedHealthCertificateAsync(Guid caregiverProfileId, DateTime todayUtc) =>
        _db.VerificationRequests.AnyAsync(request =>
            request.CaregiverProfileId == caregiverProfileId &&
            !request.IsDeleted &&
            request.RequestType == (int)VerificationRequestType.HealthCertificate &&
            request.Status == (int)CaregiverVerificationRequestStatus.Approved &&
            request.VerificationDocuments.Any(document =>
                !document.IsDeleted &&
                document.DocumentType == (int)VerificationDocumentType.HealthCertificate &&
                document.ExpiryDate >= todayUtc));

    public Task<CareRequest?> GetCareRequestForApplyAsync(Guid careRequestId) =>
        _db.CareRequests
            .Include(request => request.FamilyProfile)
                .ThenInclude(profile => profile.User)
            .FirstOrDefaultAsync(request => request.Id == careRequestId && !request.IsDeleted);

    public Task<CareRequest?> GetCareRequestForFamilyAsync(Guid careRequestId, Guid familyProfileId) =>
        _db.CareRequests
            .AsNoTracking()
            .FirstOrDefaultAsync(request =>
                request.Id == careRequestId &&
                request.FamilyProfileId == familyProfileId &&
                !request.IsDeleted);

    public Task<CareApplication?> GetExistingApplicationAsync(Guid careRequestId, Guid caregiverProfileId) =>
        _db.CareApplications.FirstOrDefaultAsync(application =>
            application.CareRequestId == careRequestId &&
            application.CaregiverProfileId == caregiverProfileId &&
            !application.IsDeleted);

    public Task<int> CountMonthlyApplicationsAsync(Guid caregiverProfileId, DateTime startOfMonth) =>
        _db.CareApplications.CountAsync(application =>
            application.CaregiverProfileId == caregiverProfileId &&
            !application.IsDeleted &&
            application.CreatedAt >= startOfMonth);

    public void AddApplication(CareApplication application) => _db.CareApplications.Add(application);

    public async Task<(List<CareApplication> Items, int Total)> GetPagedApplicationsForCaregiverAsync(
        Guid caregiverProfileId, int skip, int take)
    {
        var query = _db.CareApplications
            .Where(application => application.CaregiverProfileId == caregiverProfileId && !application.IsDeleted)
            .Include(application => application.CareRequest)
                .ThenInclude(request => request.FamilyProfile)
                    .ThenInclude(profile => profile.User);

        var total = await query.CountAsync();
        var items = await query
            .OrderByDescending(application => application.CreatedAt)
            .Skip(skip)
            .Take(take)
            .ToListAsync();

        return (items, total);
    }

    public Task<CareApplication?> GetApplicationForWithdrawAsync(Guid applicationId, Guid caregiverProfileId) =>
        _db.CareApplications.FirstOrDefaultAsync(application =>
            application.Id == applicationId &&
            application.CaregiverProfileId == caregiverProfileId &&
            !application.IsDeleted);

    public Task<CareApplication?> GetApplicationForReviewAsync(Guid applicationId) =>
        _db.CareApplications
            .Include(application => application.CareRequest)
            .Include(application => application.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .FirstOrDefaultAsync(application => application.Id == applicationId && !application.IsDeleted);

    public Task<List<CareApplication>> GetApplicationsByCareRequestAsync(Guid careRequestId, int? status) =>
        _db.CareApplications
            .Where(application =>
                application.CareRequestId == careRequestId &&
                !application.IsDeleted &&
                (!status.HasValue || application.Status == status.Value))
            .Include(application => application.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .AsNoTracking()
            .OrderBy(application => application.Status == 0 ? 0 : 1)
            .ThenByDescending(application => application.CreatedAt)
            .ToListAsync();

    public Task SaveChangesAsync() => _db.SaveChangesAsync();
}
