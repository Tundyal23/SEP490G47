using CareNest_API.Data;
using CareNest_API.Enums;
using CareNest_API.Helpers;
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
        Guid caregiverProfileId,
        int? status,
        string? search,
        int skip,
        int take)
    {
        IQueryable<CareApplication> query = _db.CareApplications
            .Where(application =>
                application.CaregiverProfileId == caregiverProfileId &&
                !application.IsDeleted &&
                !application.CareRequest.IsDeleted &&
                (application.CareRequest.ModerationNote == null ||
                 application.CareRequest.ModerationNote != SystemCareRequestMarkers.DirectHire))
            .Include(application => application.CareRequest)
                .ThenInclude(request => request.FamilyProfile)
                    .ThenInclude(profile => profile.User);

        if (status.HasValue)
            query = query.Where(application => application.Status == status.Value);

        if (!string.IsNullOrWhiteSpace(search))
        {
            var keyword = search.Trim();
            query = query.Where(application =>
                application.CareRequest.Title.Contains(keyword) ||
                (application.CareRequest.City ?? string.Empty).Contains(keyword) ||
                (application.CareRequest.District ?? string.Empty).Contains(keyword) ||
                application.CareRequest.FamilyProfile.User.FirstName.Contains(keyword) ||
                application.CareRequest.FamilyProfile.User.LastName.Contains(keyword));
        }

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

    public Task<bool> HasApprovedApplicationForFamilyAsync(Guid familyProfileId, Guid caregiverUserId) =>
        _db.CareApplications.AnyAsync(application =>
            !application.IsDeleted &&
            application.Status == (int)CareApplicationStatus.Approved &&
            !application.CareRequest.IsDeleted &&
            application.CareRequest.FamilyProfileId == familyProfileId &&
            !application.CaregiverProfile.IsDeleted &&
            application.CaregiverProfile.UserId == caregiverUserId);

    public Task SaveChangesAsync() => _db.SaveChangesAsync();
}
