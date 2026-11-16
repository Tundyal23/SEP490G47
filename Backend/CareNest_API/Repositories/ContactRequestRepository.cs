using CareNest_API.Data;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class ContactRequestRepository(CareNestDbContext db) : IContactRequestRepository
{
    public Task<FamilyProfile?> GetFamilyProfileAsync(Guid userId) =>
        db.FamilyProfiles
            .Include(profile => profile.User)
            .FirstOrDefaultAsync(profile => profile.UserId == userId && !profile.IsDeleted && !profile.User.IsDeleted);

    public Task<CaregiverProfile?> GetCaregiverProfileAsync(Guid caregiverProfileId) =>
        db.CaregiverProfiles
            .Include(profile => profile.User)
            .FirstOrDefaultAsync(profile => profile.Id == caregiverProfileId && !profile.IsDeleted &&
                !profile.User.IsDeleted && profile.User.Status == (int)UserStatus.Active);

    public Task<CaregiverProfile?> GetCaregiverProfileAsyncByUserIdAsync(Guid userId) =>
        db.CaregiverProfiles
            .Include(profile => profile.User)
            .FirstOrDefaultAsync(profile => profile.UserId == userId && !profile.IsDeleted &&
                !profile.User.IsDeleted && profile.User.Status == (int)UserStatus.Active);

    public Task<ContactRequest?> GetActiveByPairAsync(Guid familyProfileId, Guid caregiverProfileId) =>
        db.ContactRequests.FirstOrDefaultAsync(request =>
            request.FamilyProfileId == familyProfileId &&
            request.CaregiverProfileId == caregiverProfileId &&
            !request.IsDeleted);

    // Deleted/cancelled rows still represent a contact request that was sent.
    public Task<int> CountSentSinceAsync(Guid familyProfileId, DateTime startUtc) =>
        db.ContactRequests.CountAsync(request =>
            request.FamilyProfileId == familyProfileId && request.CreatedAt >= startUtc);

    public Task<ContactRequest?> GetForFamilyAsync(Guid contactRequestId, Guid familyProfileId) =>
        DetailQuery().FirstOrDefaultAsync(request =>
            request.Id == contactRequestId &&
            request.FamilyProfileId == familyProfileId &&
            !request.IsDeleted);

    public Task<ContactRequest?> GetForCaregiverAsync(Guid contactRequestId, Guid caregiverProfileId) =>
        DetailQuery().FirstOrDefaultAsync(request =>
            request.Id == contactRequestId &&
            request.CaregiverProfileId == caregiverProfileId &&
            !request.IsDeleted);

    public async Task<(List<ContactRequest> Items, int Total)> GetForFamilyAsync(
        Guid familyProfileId, int? status, int skip, int take)
    {
        var query = DetailQuery().Where(request => request.FamilyProfileId == familyProfileId && !request.IsDeleted);
        if (status.HasValue)
            query = query.Where(request => request.Status == status.Value);

        var total = await query.CountAsync();
        var items = await query
            .OrderByDescending(request => request.CreatedAt)
            .ThenByDescending(request => request.Id)
            .Skip(skip)
            .Take(take)
            .ToListAsync();
        return (items, total);
    }

    public async Task<(List<ContactRequest> Items, int Total)> GetForCaregiverAsync(
        Guid caregiverProfileId, int? status, int skip, int take)
    {
        var query = DetailQuery().Where(request => request.CaregiverProfileId == caregiverProfileId && !request.IsDeleted);
        if (status.HasValue)
            query = query.Where(request => request.Status == status.Value);

        var total = await query.CountAsync();
        var items = await query
            .OrderBy(request => request.Status == 0 ? 0 : 1)
            .ThenByDescending(request => request.CreatedAt)
            .ThenByDescending(request => request.Id)
            .Skip(skip)
            .Take(take)
            .ToListAsync();
        return (items, total);
    }

    public void Add(ContactRequest contactRequest) => db.ContactRequests.Add(contactRequest);

    public Task SaveChangesAsync() => db.SaveChangesAsync();

    private IQueryable<ContactRequest> DetailQuery() =>
        db.ContactRequests
            .Include(request => request.FamilyProfile)
                .ThenInclude(profile => profile.User)
            .Include(request => request.CaregiverProfile)
                .ThenInclude(profile => profile.User);
}
