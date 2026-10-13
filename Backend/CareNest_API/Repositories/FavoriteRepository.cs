using CareNest_API.Data;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

    public class FavoriteRepository : IFavoriteRepository
    {
    private readonly CareNestDbContext _db;

    public FavoriteRepository(CareNestDbContext db) => _db = db;

    public async Task<bool> isFavoriteCareRequest(Guid caregiverProfileId, Guid careRequestId) =>
        await _db.FavoriteCareRequests.AnyAsync(f =>
            f.CaregiverProfileId == caregiverProfileId &&
            f.CareRequestId == careRequestId &&
            !f.IsDeleted);

    public async Task addFavoriteCareRequest(Guid caregiverProfileId, Guid careRequestId)
    {
        _db.FavoriteCareRequests.Add(new FavoriteCareRequest
        {
            Id = Guid.NewGuid(),
            CaregiverProfileId = caregiverProfileId,
            CareRequestId = careRequestId,
            CreatedAt = DateTime.UtcNow,
            IsDeleted = false
        });
        await _db.SaveChangesAsync();
    }

    public async Task<bool> toggleFavoriteCareRequest(Guid caregiverProfileId, Guid careRequestId, Guid? actorUserId = null)
    {
        var nowUtc = DateTime.UtcNow;
        var record = await _db.FavoriteCareRequests
            .FirstOrDefaultAsync(f => f.CaregiverProfileId == caregiverProfileId && f.CareRequestId == careRequestId);
        if (record == null)
        {
            _db.FavoriteCareRequests.Add(new FavoriteCareRequest
            {
                Id = Guid.NewGuid(),
                CaregiverProfileId = caregiverProfileId,
                CareRequestId = careRequestId,
                CreatedAt = nowUtc,
                CreatedBy = actorUserId,
                IsDeleted = false
            });
            await _db.SaveChangesAsync();
            return true;
        }

        record.IsDeleted = !record.IsDeleted;
        record.UpdatedAt = nowUtc;
        record.UpdatedBy = actorUserId;
        await _db.SaveChangesAsync();
        return !record.IsDeleted;
    }

    public async Task<HashSet<Guid>> getFavoriteCareRequestIds(Guid caregiverProfileId, IEnumerable<Guid> careRequestIds)
    {
        var targetIds = careRequestIds.Distinct().ToList();
        if (targetIds.Count == 0) return [];

        var ids = await _db.FavoriteCareRequests
            .Where(f => f.CaregiverProfileId == caregiverProfileId && !f.IsDeleted && targetIds.Contains(f.CareRequestId))
            .Select(f => f.CareRequestId)
            .ToListAsync();

        return ids.ToHashSet();
    }

    public async Task<bool> isFavoriteCaregiver(Guid familyProfileId, Guid caregiverProfileId) =>
        await _db.FavoriteCaregivers.AnyAsync(f =>
            f.FamilyProfileId == familyProfileId &&
            f.CaregiverProfileId == caregiverProfileId &&
            !f.IsDeleted);

    public async Task<bool> toggleFavoriteCaregiver(Guid familyProfileId, Guid caregiverProfileId, Guid? actorUserId = null)
    {
        var nowUtc = DateTime.UtcNow;
        var record = await _db.FavoriteCaregivers
            .FirstOrDefaultAsync(f => f.FamilyProfileId == familyProfileId && f.CaregiverProfileId == caregiverProfileId);
        if (record == null)
        {
            _db.FavoriteCaregivers.Add(new FavoriteCaregiver
            {
                Id = Guid.NewGuid(),
                FamilyProfileId = familyProfileId,
                CaregiverProfileId = caregiverProfileId,
                CreatedAt = nowUtc,
                CreatedBy = actorUserId,
                IsDeleted = false
            });
            await _db.SaveChangesAsync();
            return true;
        }
        record.IsDeleted = !record.IsDeleted;
        record.UpdatedAt = nowUtc;
        record.UpdatedBy = actorUserId;
        await _db.SaveChangesAsync();
        return !record.IsDeleted;
    }

    public async Task<HashSet<Guid>> getFavoriteCaregiverIds(Guid familyProfileId, IEnumerable<Guid> caregiverProfileIds)
    {
        var targetIds = caregiverProfileIds.Distinct().ToList();
        if (targetIds.Count == 0) return [];

        var ids = await _db.FavoriteCaregivers
            .Where(f => f.FamilyProfileId == familyProfileId && !f.IsDeleted && targetIds.Contains(f.CaregiverProfileId))
            .Select(f => f.CaregiverProfileId)
            .ToListAsync();

        return ids.ToHashSet();
    }

    public async Task<(List<CareRequest> Items, int TotalCount)> getFavoriteCareRequests(Guid caregiverProfileId, int page, int pageSize)
    {
        page = page < 1 ? 1 : page;
        pageSize = pageSize < 1 ? 12 : Math.Min(pageSize, 50);
        var nowUtc = DateTime.UtcNow;

        var favoriteCareRequestIdsQuery = _db.FavoriteCareRequests
            .AsNoTracking()
            .Where(f =>
                f.CaregiverProfileId == caregiverProfileId &&
                !f.IsDeleted &&
                !f.CareRequest.IsDeleted &&
                f.CareRequest.ModerationStatus == (int)CareRequestModerationStatus.Approved &&
                f.CareRequest.Status == (int)CareRequestStatus.Public &&
                (!f.CareRequest.ExpiresAt.HasValue || f.CareRequest.ExpiresAt.Value >= nowUtc))
            .OrderByDescending(f => f.CreatedAt)
            .Select(f => f.CareRequestId);

        var totalCount = await favoriteCareRequestIdsQuery.CountAsync();
        var pageCareRequestIds = await favoriteCareRequestIdsQuery
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        if (pageCareRequestIds.Count == 0)
            return (new List<CareRequest>(), totalCount);

        var careOrder = pageCareRequestIds
            .Select((id, index) => new { id, index })
            .ToDictionary(item => item.id, item => item.index);

        var cares = await _db.CareRequests
            .AsNoTracking()
            .Where(j => pageCareRequestIds.Contains(j.Id) && !j.IsDeleted)
            .Include(j => j.ElderProfile)
            .Include(j => j.CareRequirements.Where(jr => !jr.IsDeleted)).ThenInclude(jr => jr.Skill)
            .Include(j => j.CareScheduleRequirements.Where(js => !js.IsDeleted))
            .Include(j => j.CareApplications.Where(application =>
                !application.IsDeleted && application.CaregiverProfileId == caregiverProfileId))
            .Include(j => j.FamilyProfile).ThenInclude(p => p.User)
            .ThenInclude(u => u.UserSubscriptions)
            .ThenInclude(s => s.SubscriptionPlan)
            .Include(j => j.FamilyProfile).ThenInclude(p => p.ElderProfiles.Where(c => !c.IsDeleted))
            .ToListAsync();

        var ordered = cares
            .Where(care => careOrder.ContainsKey(care.Id))
            .OrderBy(care => careOrder[care.Id])
            .ToList();

        return (ordered, totalCount);
    }


    public async Task<(List<CaregiverProfile> Items, int TotalCount)> getFavoriteCaregivers(Guid familyProfileId, int page, int pageSize)
    {
        page = page < 1 ? 1 : page;
        pageSize = pageSize < 1 ? 12 : Math.Min(pageSize, 50);

        var favoriteCaregiverIdsQuery = _db.FavoriteCaregivers
            .AsNoTracking()
            .Where(f =>
                f.FamilyProfileId == familyProfileId &&
                !f.IsDeleted &&
                !f.CaregiverProfile.IsDeleted &&
                !f.CaregiverProfile.User.IsDeleted &&
                f.CaregiverProfile.User.Status == (int)UserStatus.Active)
            .OrderByDescending(f => f.CreatedAt)
            .Select(f => f.CaregiverProfileId);

        var totalCount = await favoriteCaregiverIdsQuery.CountAsync();
        var pageCaregiverIds = await favoriteCaregiverIdsQuery
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        if (pageCaregiverIds.Count == 0)
            return (new List<CaregiverProfile>(), totalCount);

        var caregiverOrder = pageCaregiverIds
            .Select((id, index) => new { id, index })
            .ToDictionary(item => item.id, item => item.index);

        var caregivers = await _db.CaregiverProfiles
            .AsNoTracking()
            .Where(n => pageCaregiverIds.Contains(n.Id) && !n.IsDeleted && !n.User.IsDeleted && n.User.Status == (int)UserStatus.Active)
            .Include(n => n.User)
                .ThenInclude(u => u.UserSubscriptions)
                    .ThenInclude(s => s.SubscriptionPlan)
            .Include(n => n.CaregiverSkills.Where(s => !s.IsDeleted && !s.Skill.IsDeleted && s.Skill.IsActive))
                .ThenInclude(s => s.Skill)
            .Include(n => n.CaregiverAvailabilities.Where(a => !a.IsDeleted && a.IsAvailable))
            .ToListAsync();

        var ordered = caregivers
            .Where(caregiver => caregiverOrder.ContainsKey(caregiver.Id))
            .OrderBy(caregiver => caregiverOrder[caregiver.Id])
            .ToList();

        return (ordered, totalCount);
    }
}

