using CareNest_API.Data;
using CareNest_API.DTOs.Search;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;
    public class CareRepository : ICareRepository
{
    private readonly CareNestDbContext _db;

    public CareRepository(CareNestDbContext db)
    {
        _db = db;
    }

    public async Task<List<CareRequest>> searchCareRequests(
        SearchCareRequest filters,
        Guid? currentUserId = null,
        bool canSeeCaregiverOnlyCares = false)
    {
        var nowUtc = DateTime.UtcNow;
        var query = _db.CareRequests
            .Where(j => !j.IsDeleted)
            .Include(j => j.ElderProfile)
            .Include(j => j.CareRequirements.Where(jr => !jr.IsDeleted)).ThenInclude(jr => jr.Skill)
            .Include(j => j.CareScheduleRequirements.Where(js => !js.IsDeleted))
            .Include(j => j.FamilyProfile).ThenInclude(p => p.User)
            .ThenInclude(u => u.UserSubscriptions)
            .ThenInclude(s => s.SubscriptionPlan)
            .Include(j => j.FamilyProfile).ThenInclude(p => p.ElderProfiles.Where(c => !c.IsDeleted))
            .AsQueryable();

        query = query.Where(j =>
            j.ModerationStatus == (int)CareRequestModerationStatus.Approved &&
            (
                j.Status == (int)CareRequestStatus.Public ||
                (currentUserId.HasValue && j.FamilyProfile != null && j.FamilyProfile.UserId == currentUserId.Value)
            ));

        if (!string.IsNullOrWhiteSpace(filters.City))
            query = query.Where(j => j.City != null && j.City.ToLower().Contains(filters.City.ToLower()));

        if (!string.IsNullOrWhiteSpace(filters.District))
            query = query.Where(j => j.District != null && j.District.ToLower().Contains(filters.District.ToLower()));

        if (filters.CareType.HasValue)
            query = query.Where(j => j.CareType == filters.CareType);

        if (filters.RateMin.HasValue)
            query = query.Where(j => j.RateMin >= filters.RateMin || j.RateNegotiable);

        if (filters.MinLat.HasValue && filters.MaxLat.HasValue && filters.MinLng.HasValue && filters.MaxLng.HasValue)
        {
            var minLat = Math.Min(filters.MinLat.Value, filters.MaxLat.Value);
            var maxLat = Math.Max(filters.MinLat.Value, filters.MaxLat.Value);
            var minLng = Math.Min(filters.MinLng.Value, filters.MaxLng.Value);
            var maxLng = Math.Max(filters.MinLng.Value, filters.MaxLng.Value);

            query = query.Where(j =>
                j.Latitude.HasValue &&
                j.Longitude.HasValue &&
                (double)j.Latitude.Value >= minLat &&
                (double)j.Latitude.Value <= maxLat &&
                (double)j.Longitude.Value >= minLng &&
                (double)j.Longitude.Value <= maxLng);
        }

        var skip = (filters.Page - 1) * filters.PageSize;
        return await query
            .OrderByDescending(j => j.FamilyProfile!.User.UserSubscriptions.Any(s =>
                !s.IsDeleted &&
                s.Status == 1 &&
                s.EndDate >= nowUtc &&
                s.SubscriptionPlan.Name == "Pro"))
            .ThenByDescending(j => j.FamilyProfile!.User.UserSubscriptions.Any(s =>
                !s.IsDeleted &&
                s.Status == 1 &&
                s.EndDate >= nowUtc &&
                (s.SubscriptionPlan.Name == "Plus" || s.SubscriptionPlan.Name == "Pro")))
            .ThenByDescending(j => j.PublishedAt ?? j.CreatedAt)
            .Skip(skip)
            .Take(filters.PageSize)
            .ToListAsync();
    }

    public async Task<List<CareRequest>> searchByTitle(string? title)
    {
        var nowUtc = DateTime.UtcNow;
        var query = _db.CareRequests
            .Where(j => !j.IsDeleted
                && j.Status == (int)CareRequestStatus.Public
                && j.ModerationStatus == (int)CareRequestModerationStatus.Approved)
            .Include(j => j.ElderProfile)
            .Include(j => j.CareRequirements.Where(jr => !jr.IsDeleted)).ThenInclude(jr => jr.Skill)
            .Include(j => j.CareScheduleRequirements.Where(js => !js.IsDeleted))
            .Include(j => j.FamilyProfile).ThenInclude(p => p.User)
            .ThenInclude(u => u.UserSubscriptions)
            .ThenInclude(s => s.SubscriptionPlan)
            .Include(j => j.FamilyProfile).ThenInclude(p => p.ElderProfiles.Where(c => !c.IsDeleted))
            .AsQueryable();

        if (!string.IsNullOrWhiteSpace(title))
            query = query.Where(j => j.Title.ToLower().Contains(title.ToLower()));

        return await query
            .OrderByDescending(j => j.FamilyProfile!.User.UserSubscriptions.Any(s =>
                !s.IsDeleted &&
                s.Status == 1 &&
                s.EndDate >= nowUtc &&
                s.SubscriptionPlan.Name == "Pro"))
            .ThenByDescending(j => j.FamilyProfile!.User.UserSubscriptions.Any(s =>
                !s.IsDeleted &&
                s.Status == 1 &&
                s.EndDate >= nowUtc &&
                (s.SubscriptionPlan.Name == "Plus" || s.SubscriptionPlan.Name == "Pro")))
            .ThenByDescending(j => j.PublishedAt ?? j.CreatedAt)
            .Take(50)
            .ToListAsync();
    }

        public async Task<List<CareRequest>> getListRequests(Guid familyProfileId) =>
        await _db.CareRequests
            .Where(j => j.FamilyProfileId == familyProfileId && !j.IsDeleted)
            .Include(j => j.ElderProfile)
            .Include(j => j.CareRequirements.Where(jr => !jr.IsDeleted)).ThenInclude(jr => jr.Skill)
            .Include(j => j.CareScheduleRequirements.Where(js => !js.IsDeleted))
            .Include(j => j.CareApplications)
            .Include(j => j.FamilyProfile).ThenInclude(p => p.User)
            .ThenInclude(u => u.UserSubscriptions)
            .ThenInclude(s => s.SubscriptionPlan)
            .Include(j => j.FamilyProfile).ThenInclude(p => p.ElderProfiles.Where(c => !c.IsDeleted))
            .OrderByDescending(j => j.CreatedAt)
            .ToListAsync();

        public async Task<CareRequest?> viewDetailRequest(Guid id) =>
        await _db.CareRequests
           .Where(j => j.Id == id && !j.IsDeleted)
           .Include(j => j.ElderProfile)
           .Include(j => j.CareRequirements.Where(jr => !jr.IsDeleted)).ThenInclude(jr => jr.Skill)
           .Include(j => j.CareScheduleRequirements.Where(js => !js.IsDeleted))
           .Include(j => j.FamilyProfile).ThenInclude(p => p.User)
           .ThenInclude(u => u.UserSubscriptions)
           .ThenInclude(s => s.SubscriptionPlan)
           .Include(j => j.FamilyProfile).ThenInclude(p => p.ElderProfiles.Where(c => !c.IsDeleted))
           .Include(j => j.CareApplications)
           .FirstOrDefaultAsync();

        public async Task<bool> CareRequestExistsForFamilyAsync(Guid careId, Guid familyProfileId) =>
            await _db.CareRequests
                .AnyAsync(j => j.Id == careId && j.FamilyProfileId == familyProfileId && !j.IsDeleted);

        public async Task<FamilyProfile?> getFamilyProfileSnapshot(Guid familyProfileId) =>
            await _db.FamilyProfiles
                .Where(p => p.Id == familyProfileId && !p.IsDeleted)
                .Include(p => p.User)
                .Include(p => p.ElderProfiles.Where(c => !c.IsDeleted))
                .FirstOrDefaultAsync();

        public async Task<List<Skill>> getSkillsByNames(IEnumerable<string> names)
        {
            var normalized = names.Select(n => n.ToLower()).ToList();
            return await _db.Skills
                .Where(s => !s.IsDeleted && normalized.Contains(s.Name.ToLower()))
                .ToListAsync();
        }

        public async Task<List<Skill>> getActiveSkills() =>
            await _db.Skills
                .Where(s => !s.IsDeleted && s.IsActive)
                .OrderBy(s => s.SortOrder)
                .ThenBy(s => s.Name)
                .ToListAsync();
        public void addSkills(IEnumerable<Skill> skills) => _db.Skills.AddRange(skills);

        public async Task<CareRequest> createCareRequest(CareRequest care)
        {
            _db.CareRequests.Add(care);
            await _db.SaveChangesAsync();
            return care;
        }

    public async Task updateCareRequest(CareRequest care)
    {
        care.UpdatedAt = DateTime.UtcNow;
        _db.CareRequests.Update(care);
        await _db.SaveChangesAsync();
    }

    public async Task deleteCareRequest(CareRequest care)
    {
        care.IsDeleted = true;
        care.UpdatedAt = DateTime.UtcNow;
        await _db.SaveChangesAsync();
    }

    public void removeRequirements(IEnumerable<CareRequirement> reqs) =>
        _db.CareRequirements.RemoveRange(reqs);

    public void addRequirements(IEnumerable<CareRequirement> reqs) =>
        _db.CareRequirements.AddRange(reqs);

    public void removeScheduleRequirements(IEnumerable<CareScheduleRequirement> reqs) =>
        _db.CareScheduleRequirements.RemoveRange(reqs);

    public void addScheduleRequirements(IEnumerable<CareScheduleRequirement> reqs) =>
       _db.CareScheduleRequirements.AddRange(reqs);

    public async Task<int> countCareRequestsInCurrentMonth(Guid familyProfileId)
    {
        var startOfMonth = new DateTime(DateTime.UtcNow.Year, DateTime.UtcNow.Month, 1, 0, 0, 0, DateTimeKind.Utc);
        return await _db.CareRequests
            .Where(j => j.FamilyProfileId == familyProfileId && j.CreatedAt >= startOfMonth && !j.IsDeleted)
            .CountAsync();
    }

    public async Task<int> countActiveCareRequests(Guid familyProfileId)
    {
        var nowUtc = DateTime.UtcNow;
        return await _db.CareRequests
            .Where(j =>
                j.FamilyProfileId == familyProfileId &&
                !j.IsDeleted &&
                j.Status == (int)CareRequestStatus.Public &&
                j.ModerationStatus == (int)CareRequestModerationStatus.Approved &&
                j.ExpiresAt.HasValue &&
                j.ExpiresAt.Value >= nowUtc)
            .CountAsync();
    }

    public async Task<List<CareRequest>> GetApprovedPublicCareMissingExpiryAsync() =>
        await _db.CareRequests
            .Where(j => !j.IsDeleted
                && j.Status == (int)CareRequestStatus.Public
                && j.ModerationStatus == (int)CareRequestModerationStatus.Approved
                && j.PublishedAt.HasValue
                && !j.ExpiresAt.HasValue)
            .ToListAsync();

    public async Task<List<CareRequest>> hideExpiredRequests()
    {
        var nowUtc = DateTime.UtcNow;
        var expiredCareRequests = await _db.CareRequests
            .Where(j => !j.IsDeleted
                && j.Status == (int)CareRequestStatus.Public
                && j.ExpiresAt.HasValue
                && j.ExpiresAt < nowUtc)
            .ToListAsync();

        if (expiredCareRequests.Count == 0)
            return expiredCareRequests;

        foreach (var careRequest in expiredCareRequests)
        {
            careRequest.Status = (int)CareRequestStatus.Expired;
            careRequest.ClosedAt = nowUtc;
            careRequest.UpdatedAt = nowUtc;
        }

        await _db.SaveChangesAsync();
        return expiredCareRequests;
    }

    public async Task<(List<CareRequest> Items, int TotalCount)> GetModeratorCareRequestsAsync(
        int? status,
        int? moderationStatus,
        string? search,
        int page,
        int pageSize)
    {
        var query = _db.CareRequests
            .Where(j => !j.IsDeleted)
            .Include(j => j.FamilyProfile).ThenInclude(p => p.User)
            .Include(j => j.CareApplications)
            .AsQueryable();

        if (status.HasValue)
            query = query.Where(j => j.Status == status.Value);

        if (moderationStatus.HasValue)
            query = query.Where(j => j.ModerationStatus == moderationStatus.Value);

        if (!string.IsNullOrWhiteSpace(search))
        {
            var s = search.ToLower();
            query = query.Where(j => j.Title.ToLower().Contains(s) ||
                                    (j.FamilyProfile != null && (j.FamilyProfile.User.FirstName + " " + j.FamilyProfile.User.LastName).ToLower().Contains(s)));
        }

        var totalCount = await query.CountAsync();
        var items = await query
            .OrderByDescending(j => j.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        return (items, totalCount);
    }

    public async Task<(List<CareRequest> Items, int TotalCount)> ModeratorViewCareListAsync(
        int? status,
        int? moderationStatus,
        string? search,
        int page,
        int pageSize) =>
        await GetModeratorCareRequestsAsync(status, moderationStatus, search, page, pageSize);

    public async Task<CareRequest?> ModeratorViewCareDetailAsync(Guid careId) =>
        await viewDetailRequest(careId);
    public async Task SaveModeratedCareRequestAsync(CareRequest care) =>
        await updateCareRequest(care);

    public async Task SaveChangesAsync() =>
        await saveChanges();

    public async Task saveChanges() => await _db.SaveChangesAsync();

    public async Task<List<CareRequest>> GetCaresForCoordinateBackfillAsync(
       DateTime? createdBeforeUtc,
       int maxItems)
    {
        var take = Math.Clamp(maxItems, 1, 1000);
        var query = _db.CareRequests
            .Where(j => !j.IsDeleted)
            .AsQueryable();

        if (createdBeforeUtc.HasValue)
            query = query.Where(j => j.CreatedAt < createdBeforeUtc.Value);

        return await query
            .OrderBy(j => j.CreatedAt)
            .ThenBy(j => j.Id)
            .Take(take)
            .ToListAsync();
    }
}

