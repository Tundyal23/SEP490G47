using CareNest_API.DTOs.CareRequest;
using CareNest_API.Enums;
using CareNest_API.Models;

namespace CareNest_API.Services;

internal static class CaregiverCareRequestDiscoveryMapper
{
    public static CaregiverCareRequestDiscoveryItemResponse MapItem(
        CareRequest request, bool isFavorite, CaregiverApplicationEligibility? eligibility = null)
    {
        var application = request.CareApplications.FirstOrDefault();
        var applicationStatus = application?.Status;
        var canSubmitNewApplication = !applicationStatus.HasValue ||
            applicationStatus.Value == (int)CareApplicationStatus.Withdrawn;
        return new CaregiverCareRequestDiscoveryItemResponse
        {
            Id = request.Id,
            PosterUserId = request.FamilyProfile?.UserId,
            PosterName = GetDisplayName(request.FamilyProfile?.User),
            PosterAvatarUrl = request.FamilyProfile?.User?.AvatarUrl,
            PosterDescription = request.FamilyProfile?.FamilyDescription,
            Title = request.Title,
            Description = request.Description,
            CareType = request.CareType,
            RateMin = request.RateMin,
            RateMax = request.RateMax,
            RateType = request.RateType,
            RateNegotiable = request.RateNegotiable,
            NumberOfElders = request.NumberOfElders ?? 0,
            City = request.City,
            District = request.District,
            Latitude = request.Latitude,
            Longitude = request.Longitude,
            MinCaregiverAge = request.MinCaregiverAge,
            MaxCaregiverAge = request.MaxCaregiverAge,
            PublishedAt = request.PublishedAt,
            ExpiresAt = request.ExpiresAt,
            Requirements = request.CareRequirements
                .Where(requirement => !requirement.IsDeleted && requirement.Skill != null)
                .OrderByDescending(requirement => requirement.IsRequired)
                .ThenBy(requirement => requirement.Skill.Name)
                .Select(requirement => new CaregiverCareRequestSkillResponse
                {
                    Id = requirement.SkillId,
                    Name = requirement.Skill.Name,
                    Category = requirement.Skill.Category,
                    IsRequired = requirement.IsRequired
                })
                .ToList(),
            Schedule = request.CareScheduleRequirements
                .Where(schedule => !schedule.IsDeleted)
                .OrderBy(schedule => schedule.DayOfWeek)
                .ThenBy(schedule => schedule.TimeSlot)
                .Select(schedule => new CaregiverCareRequestScheduleResponse
                {
                    DayOfWeek = schedule.DayOfWeek,
                    TimeSlot = schedule.TimeSlot,
                    IsRequired = schedule.IsRequired
                })
                .ToList(),
            ApplicationId = application?.Id,
            ApplicationStatus = applicationStatus,
            ApplicationStatusLabel = applicationStatus.HasValue ? GetApplicationStatusLabel(applicationStatus.Value) : null,
            CanApply = canSubmitNewApplication && eligibility?.CanApply == true,
            ApplyBlockReason = canSubmitNewApplication ? eligibility?.BlockReason : null,
            IsFavorite = isFavorite
        };
    }

    public static CaregiverCareRequestDiscoveryDetailResponse MapDetail(
        CareRequest request, bool isFavorite, CaregiverApplicationEligibility? eligibility = null)
    {
        var item = MapItem(request, isFavorite, eligibility);
        return new CaregiverCareRequestDiscoveryDetailResponse
        {
            Id = item.Id,
            PosterUserId = item.PosterUserId,
            PosterName = item.PosterName,
            PosterAvatarUrl = item.PosterAvatarUrl,
            PosterDescription = item.PosterDescription,
            Title = item.Title,
            Description = item.Description,
            CareType = item.CareType,
            RateMin = item.RateMin,
            RateMax = item.RateMax,
            RateType = item.RateType,
            RateNegotiable = item.RateNegotiable,
            NumberOfElders = item.NumberOfElders,
            City = item.City,
            District = item.District,
            Latitude = item.Latitude,
            Longitude = item.Longitude,
            MinCaregiverAge = item.MinCaregiverAge,
            MaxCaregiverAge = item.MaxCaregiverAge,
            PublishedAt = item.PublishedAt,
            ExpiresAt = item.ExpiresAt,
            Requirements = item.Requirements,
            Schedule = item.Schedule,
            ApplicationId = item.ApplicationId,
            ApplicationStatus = item.ApplicationStatus,
            ApplicationStatusLabel = item.ApplicationStatusLabel,
            CanApply = item.CanApply,
            ApplyBlockReason = item.ApplyBlockReason,
            IsFavorite = item.IsFavorite
        };
    }

    private static string GetApplicationStatusLabel(int status) => status switch
    {
        (int)CareApplicationStatus.Pending => "Pending",
        (int)CareApplicationStatus.Approved => "Approved",
        (int)CareApplicationStatus.Rejected => "Rejected",
        (int)CareApplicationStatus.Withdrawn => "Withdrawn",
        _ => "Unknown"
    };

    private static string? GetDisplayName(User? user)
    {
        if (user == null)
            return null;

        var name = $"{user.LastName} {user.FirstName}".Trim();
        return string.IsNullOrWhiteSpace(name) ? null : name;
    }
}
