using CareNest_API.Data;
using CareNest_API.DTOs.Search;
using CareNest_API.DTOs.CareRequest;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;
    public class CareRepository : ICareRepository
{
    private readonly CareNestDbContext _db;
    private readonly ILogger<CareRepository> _logger;

    public CareRepository(CareNestDbContext db, ILogger<CareRepository> logger)
    {
        _db = db;
        _logger = logger;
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
            (j.ModerationNote == null || j.ModerationNote != SystemCareRequestMarkers.DirectHire) &&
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
            .Where(j => j.FamilyProfileId == familyProfileId && !j.IsDeleted &&
                (j.ModerationNote == null || j.ModerationNote != SystemCareRequestMarkers.DirectHire))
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
           .Include(j => j.ModeratedByNavigation)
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

        public async Task<List<Skill>> GetActiveSkillsByIdsAsync(IEnumerable<Guid> skillIds)
        {
            var ids = skillIds.Distinct().ToList();
            return await _db.Skills
                .Where(s => ids.Contains(s.Id) && !s.IsDeleted && s.IsActive)
                .ToListAsync();
        }

        public void addSkills(IEnumerable<Skill> skills) => _db.Skills.AddRange(skills);

        public async Task<CareRequest> createCareRequest(CareRequest care)
        {
            _db.CareRequests.Add(care);
            await _db.SaveChangesAsync();
            return care;
        }

    public async Task CreateFamilyCareRequestAsync(CareRequest care)
    {
        _db.CareRequests.Add(care);
        await _db.SaveChangesAsync();
    }

    public async Task SaveFamilyCareRequestAsync() =>
        await _db.SaveChangesAsync();

    public async Task ReplaceFamilyCareRequestDetailsAsync(
        CareRequest careRequest,
        IEnumerable<CareRequirement> requirements,
        IEnumerable<CareScheduleRequirement> schedules)
    {
        await using var transaction = await _db.Database.BeginTransactionAsync();

        // Child rows have uniqueness constraints, so replace them in two save operations.
        _db.CareRequirements.RemoveRange(careRequest.CareRequirements);
        _db.CareScheduleRequirements.RemoveRange(careRequest.CareScheduleRequirements);
        await _db.SaveChangesAsync();

        _db.CareRequirements.AddRange(requirements);
        _db.CareScheduleRequirements.AddRange(schedules);
        await _db.SaveChangesAsync();
        await transaction.CommitAsync();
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

    public async Task<CareRequest?> GetFamilyCareRequestAsync(Guid careRequestId, Guid familyProfileId) =>
        await _db.CareRequests
            .Where(request => request.Id == careRequestId
                && request.FamilyProfileId == familyProfileId
                && !request.IsDeleted)
            .Include(request => request.ElderProfile)
            .Include(request => request.CareRequirements.Where(requirement => !requirement.IsDeleted))
                .ThenInclude(requirement => requirement.Skill)
            .Include(request => request.CareScheduleRequirements.Where(schedule => !schedule.IsDeleted))
            .Include(request => request.CareApplications.Where(application => !application.IsDeleted))
            .Include(request => request.FamilyProfile)
                .ThenInclude(profile => profile.User)
            .FirstOrDefaultAsync();

    public Task<CaregiverProfile?> GetCaregiverProfileForDiscoveryAsync(Guid userId) =>
        _db.CaregiverProfiles
            .AsNoTracking()
            .FirstOrDefaultAsync(profile => profile.UserId == userId && !profile.IsDeleted);

    public async Task<(List<CareRequest> Items, int TotalCount)> GetDiscoverableCareRequestsAsync(
        CaregiverCareRequestDiscoveryQuery query,
        Guid caregiverProfileId,
        Guid currentUserId)
    {
        var careRequests = DiscoverableCareRequestQuery(caregiverProfileId, currentUserId);

        if (!string.IsNullOrWhiteSpace(query.Search))
        {
            var search = query.Search.Trim().ToLower();
            careRequests = careRequests.Where(request =>
                request.Title.ToLower().Contains(search) ||
                request.Description.ToLower().Contains(search));
        }

        if (!string.IsNullOrWhiteSpace(query.City))
        {
            var city = query.City.Trim().ToLower();
            careRequests = careRequests.Where(request => request.City != null && request.City.ToLower().Contains(city));
        }

        if (!string.IsNullOrWhiteSpace(query.District))
        {
            var district = query.District.Trim().ToLower();
            careRequests = careRequests.Where(request => request.District != null && request.District.ToLower().Contains(district));
        }

        if (query.CareType.HasValue)
            careRequests = careRequests.Where(request => request.CareType == query.CareType.Value);

        if (query.SkillIds is { Count: > 0 })
        {
            var skillIds = query.SkillIds.Distinct().ToList();
            careRequests = careRequests.Where(request => request.CareRequirements.Any(requirement =>
                !requirement.IsDeleted && skillIds.Contains(requirement.SkillId)));
        }

        if (query.MinRate.HasValue)
        {
            careRequests = careRequests.Where(request => request.RateNegotiable ||
                (request.RateMax.HasValue && request.RateMax.Value >= query.MinRate.Value));
        }

        if (query.MaxRate.HasValue)
        {
            careRequests = careRequests.Where(request => request.RateNegotiable ||
                (request.RateMin.HasValue && request.RateMin.Value <= query.MaxRate.Value));
        }

        if (query.DayOfWeek.HasValue)
            careRequests = careRequests.Where(request => request.CareScheduleRequirements.Any(schedule =>
                !schedule.IsDeleted && schedule.DayOfWeek == query.DayOfWeek.Value));

        if (query.TimeSlot.HasValue)
            careRequests = careRequests.Where(request => request.CareScheduleRequirements.Any(schedule =>
                !schedule.IsDeleted && schedule.TimeSlot == query.TimeSlot.Value));

        var queryStopwatch = System.Diagnostics.Stopwatch.StartNew();
        var totalCount = await careRequests.CountAsync();
        var countElapsedMilliseconds = queryStopwatch.ElapsedMilliseconds;
        careRequests = query.SortBy switch
        {
            "rate_low_to_high" => careRequests.OrderBy(request => request.RateMin ?? decimal.MaxValue)
                .ThenByDescending(request => request.PublishedAt ?? request.CreatedAt),
            "rate_high_to_low" => careRequests.OrderByDescending(request => request.RateMax ?? request.RateMin ?? decimal.Zero)
                .ThenByDescending(request => request.PublishedAt ?? request.CreatedAt),
            _ => careRequests.OrderByDescending(request => request.PublishedAt ?? request.CreatedAt)
        };

        var items = await careRequests
            .Skip((query.Page - 1) * query.PageSize)
            .Take(query.PageSize)
            .AsSplitQuery()
            .ToListAsync();

        _logger.LogInformation(
            "Care request discovery database queries completed. CountQueryMs: {CountQueryMilliseconds}; ItemsQueryMs: {ItemsQueryMilliseconds}; Page: {Page}; PageSize: {PageSize}; TotalCount: {TotalCount}.",
            countElapsedMilliseconds,
            queryStopwatch.ElapsedMilliseconds - countElapsedMilliseconds,
            query.Page,
            query.PageSize,
            totalCount);

        return (items, totalCount);
    }

    public Task<CareRequest?> GetDiscoverableCareRequestDetailAsync(
        Guid careRequestId,
        Guid caregiverProfileId,
        Guid currentUserId) =>
        DiscoverableCareRequestQuery(caregiverProfileId, currentUserId)
            .Where(request => request.Id == careRequestId)
            .AsSplitQuery()
            .FirstOrDefaultAsync();

    public async Task<CaregiverCareRequestFilterOptionsResponse> GetCaregiverCareRequestFilterOptionsAsync()
    {
        var stopwatch = System.Diagnostics.Stopwatch.StartNew();
        var now = DateTime.UtcNow;
        var discoverableRequests = _db.CareRequests
            .AsNoTracking()
            .Where(request => !request.IsDeleted
                && request.Status == (int)CareRequestStatus.Public
                && request.ModerationStatus == (int)CareRequestModerationStatus.Approved
                && (!request.ExpiresAt.HasValue || request.ExpiresAt.Value >= now));

        var cities = await discoverableRequests
            .Where(request => request.City != null && request.City != string.Empty)
            .Select(request => request.City!)
            .Distinct()
            .OrderBy(city => city)
            .ToListAsync();
        var citiesElapsedMilliseconds = stopwatch.ElapsedMilliseconds;

        var districts = await discoverableRequests
            .Where(request => request.City != null && request.City != string.Empty
                && request.District != null && request.District != string.Empty)
            .Select(request => new { request.City, request.District })
            .Distinct()
            .OrderBy(item => item.City)
            .ThenBy(item => item.District)
            .ToListAsync();
        var districtsElapsedMilliseconds = stopwatch.ElapsedMilliseconds;

        var careTypes = await discoverableRequests
            .Select(request => request.CareType)
            .Distinct()
            .OrderBy(careType => careType)
            .ToListAsync();
        var careTypesElapsedMilliseconds = stopwatch.ElapsedMilliseconds;

        var skills = await _db.CareRequirements
            .AsNoTracking()
            .Where(requirement => !requirement.IsDeleted
                && !requirement.CareRequest.IsDeleted
                && requirement.CareRequest.Status == (int)CareRequestStatus.Public
                && requirement.CareRequest.ModerationStatus == (int)CareRequestModerationStatus.Approved
                && (!requirement.CareRequest.ExpiresAt.HasValue || requirement.CareRequest.ExpiresAt.Value >= now)
                && !requirement.Skill.IsDeleted
                && requirement.Skill.IsActive)
            .Select(requirement => new CaregiverCareRequestFilterSkillResponse
            {
                Id = requirement.Skill.Id,
                Name = requirement.Skill.Name,
                Category = requirement.Skill.Category
            })
            .Distinct()
            .OrderBy(skill => skill.Category)
            .ThenBy(skill => skill.Name)
            .ToListAsync();

        _logger.LogInformation(
            "Care request filter option database queries completed. CitiesMs: {CitiesMilliseconds}; DistrictsMs: {DistrictsMilliseconds}; CareTypesMs: {CareTypesMilliseconds}; SkillsMs: {SkillsMilliseconds}.",
            citiesElapsedMilliseconds,
            districtsElapsedMilliseconds - citiesElapsedMilliseconds,
            careTypesElapsedMilliseconds - districtsElapsedMilliseconds,
            stopwatch.ElapsedMilliseconds - careTypesElapsedMilliseconds);

        return new CaregiverCareRequestFilterOptionsResponse
        {
            Cities = cities,
            DistrictsByCity = districts
                .GroupBy(item => item.City!)
                .ToDictionary(group => group.Key, group => group.Select(item => item.District!).ToList()),
            CareTypes = careTypes,
            Skills = skills
        };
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
            .Where(j => j.FamilyProfileId == familyProfileId && j.CreatedAt >= startOfMonth)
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
            .Where(j => !j.IsDeleted &&
                (j.ModerationNote == null || j.ModerationNote != SystemCareRequestMarkers.DirectHire))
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
        await _db.CareRequests
            .Where(request => request.Id == careId)
            .Include(request => request.ElderProfile)
            .Include(request => request.CareRequirements.Where(requirement => !requirement.IsDeleted))
                .ThenInclude(requirement => requirement.Skill)
            .Include(request => request.CareScheduleRequirements.Where(schedule => !schedule.IsDeleted))
            .Include(request => request.FamilyProfile).ThenInclude(profile => profile.User)
            .Include(request => request.ModeratedByNavigation)
            .Include(request => request.CareApplications)
            .FirstOrDefaultAsync();
    public async Task SaveModeratedCareRequestAsync(CareRequest care) =>
        await updateCareRequest(care);

    public async Task SaveChangesAsync() =>
        await saveChanges();

    public async Task saveChanges() => await _db.SaveChangesAsync();

    private IQueryable<CareRequest> DiscoverableCareRequestQuery(Guid caregiverProfileId, Guid currentUserId)
    {
        var now = DateTime.UtcNow;
        return _db.CareRequests
            .AsNoTracking()
            .Where(request => !request.IsDeleted
                && request.Status == (int)CareRequestStatus.Public
                && request.ModerationStatus == (int)CareRequestModerationStatus.Approved
                && (!request.ExpiresAt.HasValue || request.ExpiresAt.Value >= now)
                && request.FamilyProfile.UserId != currentUserId)
            .Include(request => request.CareRequirements.Where(requirement => !requirement.IsDeleted))
                .ThenInclude(requirement => requirement.Skill)
            .Include(request => request.CareScheduleRequirements.Where(schedule => !schedule.IsDeleted))
            .Include(request => request.FamilyProfile)
                .ThenInclude(profile => profile.User)
            .Include(request => request.CareApplications.Where(application =>
                !application.IsDeleted && application.CaregiverProfileId == caregiverProfileId));
    }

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

