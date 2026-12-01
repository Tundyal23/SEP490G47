using CareNest_API.Data;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class VerificationRepository : IVerificationRepository
{
    private readonly CareNestDbContext _db;

    public VerificationRepository(CareNestDbContext db) => _db = db;

    public Task<CaregiverProfile?> GetCaregiverProfileByUserIdAsync(Guid userId) =>
        _db.CaregiverProfiles
            .Include(profile => profile.User)
            .FirstOrDefaultAsync(profile => profile.UserId == userId && !profile.IsDeleted);

    public Task<CaregiverCertificate?> GetCertificateForCaregiverAsync(Guid certificateId, Guid caregiverProfileId) =>
        _db.CaregiverCertificates.FirstOrDefaultAsync(certificate =>
            certificate.Id == certificateId &&
            certificate.CaregiverProfileId == caregiverProfileId &&
            !certificate.IsDeleted);

    public Task<bool> HasOpenRequestAsync(Guid caregiverProfileId, int requestType, Guid? caregiverCertificateId = null) =>
        _db.VerificationRequests.AnyAsync(request =>
            request.CaregiverProfileId == caregiverProfileId &&
            request.RequestType == requestType &&
            request.CaregiverCertificateId == caregiverCertificateId &&
            !request.IsDeleted &&
            (request.Status == 0 || request.Status == 1));

    public Task<bool> HasApprovedHealthCertificateAsync(Guid caregiverProfileId, DateTime todayUtc) =>
        _db.VerificationRequests.AnyAsync(request =>
            request.CaregiverProfileId == caregiverProfileId && !request.IsDeleted &&
            request.RequestType == (int)VerificationRequestType.HealthCertificate &&
            request.Status == (int)CaregiverVerificationRequestStatus.Approved &&
            request.VerificationDocuments.Any(document => !document.IsDeleted &&
                document.DocumentType == (int)VerificationDocumentType.HealthCertificate &&
                document.ExpiryDate >= todayUtc));

    public Task<VerificationRequest?> GetRequestForCaregiverAsync(Guid requestId, Guid caregiverProfileId) =>
        QueryWithDetails()
            .FirstOrDefaultAsync(request => request.Id == requestId && request.CaregiverProfileId == caregiverProfileId && !request.IsDeleted);

    public Task<VerificationRequest?> GetRequestForModeratorAsync(Guid requestId) =>
        QueryWithDetails().FirstOrDefaultAsync(request => request.Id == requestId && !request.IsDeleted);

    public Task<List<VerificationRequest>> GetHistoryForCaregiverAsync(Guid caregiverProfileId) =>
        QueryWithDetails()
            .Where(request => request.CaregiverProfileId == caregiverProfileId && !request.IsDeleted)
            .OrderByDescending(request => request.CreatedAt)
            .ToListAsync();

    public async Task<(List<VerificationRequest> Items, int TotalCount)> GetModeratorListAsync(
        int? status, int? requestType, string? search, int page, int pageSize)
    {
        // The list only needs caregiver identity and certificate name. Loading documents
        // and reviewer details here makes every page request much more expensive.
        var query = _db.VerificationRequests
            .AsNoTracking()
            .Include(request => request.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .Include(request => request.CaregiverCertificate)
            .Where(request => !request.IsDeleted);
        if (status.HasValue)
            query = query.Where(request => request.Status == status.Value);
        if (requestType.HasValue)
            query = query.Where(request => request.RequestType == requestType.Value);
        if (!string.IsNullOrWhiteSpace(search))
        {
            var value = search.Trim();
            query = query.Where(request =>
                request.CaregiverProfile.User.Email.Contains(value) ||
                request.CaregiverProfile.User.FirstName.Contains(value) ||
                request.CaregiverProfile.User.LastName.Contains(value));
        }

        var totalCount = await query.CountAsync();
        var items = await query
            .OrderBy(request => request.Status == 1 ? 0 : 1)
            .ThenByDescending(request => request.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        return (items, totalCount);
    }

    public async Task<(List<VerificationRequest> Items, int TotalCount)> GetCaregiverPageAsync(Guid profileId, int? status, int page, int pageSize)
    {
        var query = QueryWithDetails().AsNoTracking().Where(r => r.CaregiverProfileId == profileId && !r.IsDeleted);
        if (status.HasValue) query = query.Where(r => r.Status == status.Value);
        var count = await query.CountAsync();
        var items = await query.OrderByDescending(r => r.CreatedAt).ThenByDescending(r => r.Id)
            .Skip((page - 1) * pageSize).Take(pageSize).ToListAsync();
        return (items, count);
    }

    public void AddRequest(VerificationRequest request) => _db.VerificationRequests.Add(request);
    public void AddCertificate(CaregiverCertificate certificate) => _db.CaregiverCertificates.Add(certificate);
    public void AddDocument(VerificationDocument document) => _db.VerificationDocuments.Add(document);
    public void UpdateDocument(VerificationDocument document) => _db.VerificationDocuments.Update(document);
    public Task SaveChangesAsync() => _db.SaveChangesAsync();

    private IQueryable<VerificationRequest> QueryWithDetails() =>
        _db.VerificationRequests
            .Include(request => request.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .Include(request => request.CaregiverCertificate)
            .Include(request => request.ReviewedByNavigation)
            .Include(request => request.VerificationDocuments);
}
