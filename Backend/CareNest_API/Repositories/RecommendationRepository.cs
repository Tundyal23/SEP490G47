using CareNest_API.Data;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class RecommendationRepository(CareNestDbContext db) : IRecommendationRepository
{
    public Task<CareRequest?> GetOwnedCareRequestAsync(Guid careRequestId, Guid familyUserId) =>
        CareRequestDetailsQuery()
            .FirstOrDefaultAsync(request => request.Id == careRequestId && request.FamilyProfile.UserId == familyUserId);

    public Task<CaregiverProfile?> GetCaregiverProfileAsync(Guid caregiverUserId) =>
        CaregiverDetailsQuery()
            .FirstOrDefaultAsync(profile => profile.UserId == caregiverUserId);

    public Task<List<CaregiverProfile>> GetEligibleCaregiversAsync(Guid excludedFamilyUserId) =>
        CaregiverDetailsQuery()
            .Where(profile => profile.UserId != excludedFamilyUserId
                && profile.VerificationStatus == (int)VerificationStatus.Approved
                && profile.User.Status == (int)UserStatus.Active)
            .AsSplitQuery()
            .ToListAsync();

    public Task<List<CareRequest>> GetEligibleCareRequestsAsync(Guid excludedCaregiverUserId)
    {
        var nowUtc = DateTime.UtcNow;
        return CareRequestDetailsQuery()
            .Where(request => request.FamilyProfile.UserId != excludedCaregiverUserId
                && request.Status == (int)CareRequestStatus.Public
                && request.ModerationStatus == (int)CareRequestModerationStatus.Approved
                && (!request.ExpiresAt.HasValue || request.ExpiresAt >= nowUtc))
            .AsSplitQuery()
            .ToListAsync();
    }

    public Task SaveChangesAsync() => db.SaveChangesAsync();

    private IQueryable<CaregiverProfile> CaregiverDetailsQuery() =>
        db.CaregiverProfiles
            .Where(profile => !profile.IsDeleted && !profile.User.IsDeleted)
            .Include(profile => profile.User)
            .Include(profile => profile.CaregiverSkills.Where(skill => !skill.IsDeleted && !skill.Skill.IsDeleted && skill.Skill.IsActive))
                .ThenInclude(skill => skill.Skill)
            .Include(profile => profile.CaregiverAvailabilities.Where(slot => !slot.IsDeleted && slot.IsAvailable));

    private IQueryable<CareRequest> CareRequestDetailsQuery() =>
        db.CareRequests
            .Where(request => !request.IsDeleted)
            .Include(request => request.FamilyProfile)
                .ThenInclude(profile => profile.User)
            .Include(request => request.CareRequirements.Where(requirement => !requirement.IsDeleted && !requirement.Skill.IsDeleted && requirement.Skill.IsActive))
                .ThenInclude(requirement => requirement.Skill)
            .Include(request => request.CareScheduleRequirements.Where(slot => !slot.IsDeleted));
}
