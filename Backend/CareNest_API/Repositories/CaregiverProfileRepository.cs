using CareNest_API.Data;
using CareNest_API.DTOs.Caregiver;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;
    public class CaregiverProfileRepository : ICaregiverProfileRepository
{
    private readonly CareNestDbContext _db;

    public CaregiverProfileRepository(CareNestDbContext db) => _db = db;

    public async Task<CaregiverProfile?> FindByUserIdAsync(Guid userId) =>
        await _db.CaregiverProfiles.FirstOrDefaultAsync(cp => cp.UserId == userId && !cp.IsDeleted);
    
    public async Task<CaregiverProfile?> FindByIdWithUserAsync(Guid caregiverProfileId) =>
        await _db.CaregiverProfiles
            .Include(cp => cp.User)
            .FirstOrDefaultAsync(cp => cp.Id == caregiverProfileId && !cp.IsDeleted);

    public IQueryable<CaregiverProfile> GetSearchQuery() =>
        _db.CaregiverProfiles
            .Where(cp => !cp.IsDeleted && !cp.User.IsDeleted && cp.User.Status == (int)UserStatus.Active)
            .Include(cp => cp.User)
                .ThenInclude(u => u.UserSubscriptions)
                    .ThenInclude(us => us.SubscriptionPlan)
            .Include(cp => cp.CaregiverSkills.Where(cs => !cs.IsDeleted && !cs.Skill.IsDeleted && cs.Skill.IsActive))
                .ThenInclude(cs => cs.Skill)
            .Include(cp => cp.CaregiverAvailabilities.Where(a => !a.IsDeleted && a.IsAvailable))
            .AsSplitQuery()
            .AsQueryable();

    public async Task<(List<CaregiverProfile> Items, int TotalCount)> SearchAsync(
        CaregiverListRequest request,
        IEnumerable<Guid> skillIds)
    {
        var query = GetSearchQuery();

        if (!string.IsNullOrWhiteSpace(request.Keyword))
        {
            var keyword = request.Keyword.Trim().ToLower();
            query = query.Where(n =>
                (n.User.FirstName + " " + n.User.LastName).ToLower().Contains(keyword) ||
                (n.Bio != null && n.Bio.ToLower().Contains(keyword)) ||
                (n.User.City != null && n.User.City.ToLower().Contains(keyword)) ||
                (n.User.District != null && n.User.District.ToLower().Contains(keyword)) ||
                n.CaregiverSkills.Any(cs => !cs.IsDeleted && cs.Skill.Name.ToLower().Contains(keyword)));
        }

        if (!string.IsNullOrWhiteSpace(request.City))
        {
            var city = request.City.Trim().ToLower();
            query = query.Where(n => n.User.City != null && n.User.City.ToLower().Contains(city));
        }

        if (!string.IsNullOrWhiteSpace(request.District))
        {
            var district = request.District.Trim().ToLower();
            query = query.Where(n => n.User.District != null && n.User.District.ToLower().Contains(district));
        }

        if (request.MinExperience.HasValue)
            query = query.Where(n => n.YearsOfExperience.HasValue && n.YearsOfExperience.Value >= request.MinExperience.Value);

        if (request.VerificationStatus.HasValue)
            query = query.Where(n => n.VerificationStatus == request.VerificationStatus.Value);

        if (request.MinExpectedSalary.HasValue)
            query = query.Where(n =>
                (n.ExpectedRateMin.HasValue && n.ExpectedRateMin.Value >= request.MinExpectedSalary.Value) ||
                (n.ExpectedRateMax.HasValue && n.ExpectedRateMax.Value >= request.MinExpectedSalary.Value));

        if (request.MaxExpectedSalary.HasValue)
            query = query.Where(n =>
                (n.ExpectedRateMin.HasValue && n.ExpectedRateMin.Value <= request.MaxExpectedSalary.Value) ||
                (n.ExpectedRateMax.HasValue && n.ExpectedRateMax.Value <= request.MaxExpectedSalary.Value));

        if (request.DayOfWeek.HasValue && request.TimeSlot.HasValue)
        {
            // When both filters are provided, they must match on the same availability slot.
            query = query.Where(n => n.CaregiverAvailabilities.Any(a =>
                !a.IsDeleted &&
                a.IsAvailable &&
                a.DayOfWeek == request.DayOfWeek.Value &&
                a.TimeSlot == request.TimeSlot.Value));
        }
        else
        {
            if (request.DayOfWeek.HasValue)
                query = query.Where(n => n.CaregiverAvailabilities.Any(a => !a.IsDeleted && a.IsAvailable && a.DayOfWeek == request.DayOfWeek.Value));

            if (request.TimeSlot.HasValue)
                query = query.Where(n => n.CaregiverAvailabilities.Any(a => !a.IsDeleted && a.IsAvailable && a.TimeSlot == request.TimeSlot.Value));
        }

        var skillIdList = skillIds.Distinct().ToList();
        if (skillIdList.Count > 0)
            query = query.Where(n => n.CaregiverSkills.Any(cs => !cs.IsDeleted && skillIdList.Contains(cs.SkillId)));

        if (request.MinAge.HasValue || request.MaxAge.HasValue)
        {
            var today = DateOnly.FromDateTime(DateTime.UtcNow);

            if (request.MinAge.HasValue)
            {
                var maxBirthDate = today.AddYears(-request.MinAge.Value);
                query = query.Where(n => n.User.DateOfBirth.HasValue && n.User.DateOfBirth.Value <= maxBirthDate);
            }

            if (request.MaxAge.HasValue)
            {
                var minBirthDate = today.AddYears(-(request.MaxAge.Value + 1)).AddDays(1);
                query = query.Where(n => n.User.DateOfBirth.HasValue && n.User.DateOfBirth.Value >= minBirthDate);
            }
        }

        var page = request.Page < 1 ? 1 : request.Page;
        var pageSize = request.PageSize < 1 ? 12 : Math.Min(request.PageSize, 50);

        var totalCount = await query.CountAsync();
        var nowUtc = DateTime.UtcNow;
        var planRows = await _db.SubscriptionPlans.AsNoTracking().ToListAsync();
        var discoveryFlags = planRows.Select(p => new { p.Id, Flags = CareNest_API.Helpers.SubscriptionPlanMetadataHelper.GetCaregiverDiscoveryFlags(p) }).ToList();
        var priorityPlanIds = discoveryFlags.Where(p => p.Flags.Priority).Select(p => p.Id).ToList();
        var featuredPlanIds = discoveryFlags.Where(p => p.Flags.Featured).Select(p => p.Id).ToList();
        IOrderedQueryable<CaregiverProfile> ordered;
        if (priorityPlanIds.Count > 0)
        {
            ordered = query.OrderByDescending(n => n.User.UserSubscriptions.Any(s =>
                !s.IsDeleted && s.Status == 1 && s.EndDate >= nowUtc && priorityPlanIds.Contains(s.SubscriptionPlanId)));
            if (featuredPlanIds.Count > 0)
                ordered = ordered.ThenByDescending(n => n.User.UserSubscriptions.Any(s =>
                    !s.IsDeleted && s.Status == 1 && s.EndDate >= nowUtc && featuredPlanIds.Contains(s.SubscriptionPlanId)));
            ordered = ordered.ThenByDescending(n => n.VerificationStatus == 2);
        }
        else if (featuredPlanIds.Count > 0)
        {
            ordered = query.OrderByDescending(n => n.User.UserSubscriptions.Any(s =>
                !s.IsDeleted && s.Status == 1 && s.EndDate >= nowUtc && featuredPlanIds.Contains(s.SubscriptionPlanId)))
                .ThenByDescending(n => n.VerificationStatus == 2);
        }
        else ordered = query.OrderByDescending(n => n.VerificationStatus == 2);
        var items = await ordered            .ThenByDescending(n => n.AverageRating)
            .ThenByDescending(n => n.YearsOfExperience)
            .ThenBy(n => n.User.FirstName)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        return (items, totalCount);
    }

    public async Task<CaregiverProfile?> GetDetailAsync(Guid caregiverProfileId) =>
        await GetSearchQuery().FirstOrDefaultAsync(cp => cp.Id == caregiverProfileId);

    public void Add(CaregiverProfile profile) => _db.CaregiverProfiles.Add(profile);

    public async Task SaveChangesAsync() => await _db.SaveChangesAsync();
}
