using CareNest_API.Helpers;
using CareNest_API.DTOs.Caregiver;
using CareNest_API.DTOs.Subcription;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;
    public class CaregiverService : ICaregiverService
    {
        private readonly ICaregiverProfileRepository _caregiverProfileRepository;
        private readonly IFavoriteRepository _favoriteRepository;
        private readonly INotificationService _notificationService;
        private readonly IAvatarUrlResolver _avatarUrlResolver;

        public CaregiverService(
            ICaregiverProfileRepository caregiverProfileRepository,
            IFavoriteRepository favoriteRepository,
            INotificationService notificationService,
            IAvatarUrlResolver avatarUrlResolver)
        {
            _caregiverProfileRepository = caregiverProfileRepository;
            _favoriteRepository = favoriteRepository;
            _notificationService = notificationService;
            _avatarUrlResolver = avatarUrlResolver;
    }

    public async Task<CaregiverPagedResultResponse> GetListAsync(CaregiverListRequest request, Guid? currentFamilyProfileId = null)
    {
        var parsedSkillIds = ParseSkillIds(request.SkillIds);
        var page = request.Page < 1 ? 1 : request.Page;
        var pageSize = request.PageSize < 1 ? 12 : Math.Min(request.PageSize, 50);
        var (items, totalCount) = await _caregiverProfileRepository.SearchAsync(request, parsedSkillIds);
        var favoriteCaregiverIds = currentFamilyProfileId.HasValue
            ? await _favoriteRepository.getFavoriteCaregiverIds(currentFamilyProfileId.Value, items.Select(item => item.Id))
            : [];

        return new CaregiverPagedResultResponse
        {
            Items = items.Select(item => MapToListResponse(item, favoriteCaregiverIds)).ToList(),
            TotalCount = totalCount,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<CaregiverDetailResponse> GetDetailAsync(Guid caregiverProfileId, Guid? currentFamilyProfileId = null)
    {
        var caregiver = await _caregiverProfileRepository.GetDetailAsync(caregiverProfileId)
            ?? throw new KeyNotFoundException("Không tìm thấy hồ sơ người chăm sóc.");

        var isFavorite = currentFamilyProfileId.HasValue &&
                         await _favoriteRepository.isFavoriteCaregiver(currentFamilyProfileId.Value, caregiverProfileId);

        return MapToDetailResponse(caregiver, isFavorite);
    }

    public async Task<CaregiverPagedResultResponse> GetFavoritesAsync(Guid familyProfileId, int page = 1, int pageSize = 12)
    {
        page = page < 1 ? 1 : page;
        pageSize = pageSize < 1 ? 12 : Math.Min(pageSize, 50);

        var (items, totalCount) = await _favoriteRepository.getFavoriteCaregivers(familyProfileId, page, pageSize);
        var favoriteCaregiverIds = items.Select(item => item.Id).ToHashSet();

        return new CaregiverPagedResultResponse
        {
            Items = items
            .OfType<CaregiverProfile>()
            .Select(item => MapToListResponse(item, favoriteCaregiverIds)).ToList(),
            TotalCount = totalCount,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<(bool IsFavorite, Guid CaregiverUserId)> ToggleFavoriteAsync(Guid familyProfileId, Guid caregiverProfileId, Guid actorUserId)
    {
        var caregiver = await _caregiverProfileRepository.GetDetailAsync(caregiverProfileId)
            ?? throw new KeyNotFoundException("Không tìm thấy hồ sơ người chăm sóc.");

        if (caregiver.IsDeleted || caregiver.User.IsDeleted)
            throw new InvalidOperationException("Hồ sơ người chăm sóc không hợp lệ.");

        var isFavorite = await _favoriteRepository.toggleFavoriteCaregiver(familyProfileId, caregiverProfileId, actorUserId);
        if (isFavorite)
        {
            await _notificationService.createNotification(
                caregiver.UserId,
                "Hồ sơ của bạn vừa được yêu thích",
                "Có một gia đình vừa tìm hồ sơ của bạn.",
                NotificationTypes.CaregiverProfileFavorited,
                caregiverProfileId,
                "CaregiverProfile",
                actorUserId);
        }

        return (isFavorite, caregiver.UserId);
    }

    private static List<Guid> ParseSkillIds(string? skillIds)
    {
        if (string.IsNullOrWhiteSpace(skillIds))
            return [];

        return skillIds
            .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
            .Select(value => Guid.TryParse(value, out var id) ? id : Guid.Empty)
            .Where(id => id != Guid.Empty)
            .Distinct()
            .ToList();
    }

    private CaregiverListItemResponse MapToListResponse(CaregiverProfile caregiver, HashSet<Guid>? favoriteCaregiverIds = null)
    {
        var entitlement = getCaregiverEntitlement(caregiver);
        var educationLevel = caregiver.EducationLevel.HasValue && Enum.IsDefined(typeof(EducationLevel), caregiver.EducationLevel.Value)
            ? (EducationLevel?)caregiver.EducationLevel.Value
            : null;
        var verificationStatus = Enum.IsDefined(typeof(VerificationStatus), caregiver.VerificationStatus)
            ? (VerificationStatus)caregiver.VerificationStatus
            : VerificationStatus.NotSubmitted;

        return new CaregiverListItemResponse
        {
            Id = caregiver.Id,
            UserId = caregiver.UserId,
            IsFavorite = favoriteCaregiverIds?.Contains(caregiver.Id) == true,
            FullName = $"{caregiver.User.FirstName} {caregiver.User.LastName}".Trim(),
            AvatarUrl = _avatarUrlResolver.Resolve(caregiver.User.AvatarUrl),
            Bio = caregiver.Bio,
            City = caregiver.User.City,
            District = caregiver.User.District,
            Age = CalculateAge(caregiver.User.DateOfBirth),
            YearsOfExperience = caregiver.YearsOfExperience,
            ExpectedSalaryMin = caregiver.ExpectedRateMin   ,
            ExpectedSalaryMax = caregiver.ExpectedRateMax,
            AverageRating = caregiver.AverageRating,
            TotalReviews = caregiver.TotalReviews,
            SubscriptionPlanCode = entitlement.PlanCode,
            FeaturedBadge = entitlement.Benefits.FeaturedBadge,
            SearchPriority = entitlement.Benefits.SearchPriority,
            VerificationStatus = caregiver.VerificationStatus,
            VerificationStatusLabel = EnumDisplayHelper.GetDisplayName(verificationStatus),
            EducationLevel = caregiver.EducationLevel,
            EducationLevelLabel = educationLevel.HasValue ? EnumDisplayHelper.GetDisplayName(educationLevel.Value) : null,
            Skills = caregiver.CaregiverSkills
                .Where(skill => !skill.IsDeleted && !skill.Skill.IsDeleted && skill.Skill.IsActive)
                .OrderBy(skill => skill.Skill.SortOrder)
                .ThenBy(skill => skill.Skill.Name)
                .Select(MapSkill)
                .ToList(),
            AvailabilitySlots = caregiver.CaregiverAvailabilities
                .Where(slot => !slot.IsDeleted && slot.IsAvailable)
                .OrderBy(slot => slot.TimeSlot)
                .ThenBy(slot => slot.DayOfWeek)
                .Select(MapAvailabilitySlot)
                .ToList(),
            Latitude = (double?)caregiver.User.Latitude,
            Longitude = (double?)caregiver.User.Longitude
        };
    }

    private CaregiverDetailResponse MapToDetailResponse(CaregiverProfile caregiver, bool isFavorite)
    {
        var listItem = MapToListResponse(caregiver, isFavorite ? new HashSet<Guid> { caregiver.Id } : null);
        return new CaregiverDetailResponse
        {
            Id = listItem.Id,
            UserId = listItem.UserId,
            IsFavorite = listItem.IsFavorite,
            FullName = listItem.FullName,
            AvatarUrl = listItem.AvatarUrl,
            Bio = listItem.Bio,
            City = listItem.City,
            District = listItem.District,
            Age = listItem.Age,
            YearsOfExperience = listItem.YearsOfExperience,
            ExpectedSalaryMin = listItem.ExpectedSalaryMin,
            ExpectedSalaryMax = listItem.ExpectedSalaryMax,
            AverageRating = listItem.AverageRating,
            TotalReviews = listItem.TotalReviews,
            VerificationStatus = listItem.VerificationStatus,
            VerificationStatusLabel = listItem.VerificationStatusLabel,
            EducationLevel = listItem.EducationLevel,
            EducationLevelLabel = listItem.EducationLevelLabel,
            Skills = listItem.Skills,
            AvailabilitySlots = listItem.AvailabilitySlots,
            PhoneNumber = caregiver.User.PhoneNumber,
            Address = caregiver.User.Address,
            Ward = caregiver.User.Ward,
            MaxTravelDistance = caregiver.MaxTravelDistance,
            VerifiedAt = caregiver.VerifiedAt,
            Latitude = listItem.Latitude,
            Longitude = listItem.Longitude
        };
    }

    private static CaregiverSkillResponse MapSkill(CaregiverSkill skill)
    {
        ProficiencyLevel? proficiency = null;
        if (skill.ProficiencyLevel.HasValue && Enum.IsDefined(typeof(ProficiencyLevel), skill.ProficiencyLevel.Value))
            proficiency = (ProficiencyLevel)skill.ProficiencyLevel.Value;

        return new CaregiverSkillResponse
        {
            SkillId = skill.SkillId,
            SkillName = skill.Skill.Name,
            Category = skill.Skill.Category,
            ProficiencyLevel = skill.ProficiencyLevel,
            ProficiencyLevelLabel = proficiency.HasValue ? EnumDisplayHelper.GetDisplayName(proficiency.Value) : null
        };
    }


    private static int? CalculateAge(DateOnly? dateOfBirth)
    {
        if (!dateOfBirth.HasValue)
            return null;

        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var age = today.Year - dateOfBirth.Value.Year;
        if (dateOfBirth.Value > today.AddYears(-age))
            age--;

        return age < 0 ? null : age;
    }

    private static CaregiverAvailabilitySlotResponse MapAvailabilitySlot(CaregiverAvailability slot) =>
        new()
        {
            DayOfWeek = slot.DayOfWeek,
            DayLabel = GetDayLabel(slot.DayOfWeek),
            TimeSlot = slot.TimeSlot,
            TimeSlotLabel = GetTimeSlotLabel(slot.TimeSlot)
        };


    private static (string? PlanCode, SubscriptionBenefitResponse Benefits) getCaregiverEntitlement(CaregiverProfile caregiver)
    {
        var nowUtc = DateTime.UtcNow;
        var activeSubscription = caregiver.User?.UserSubscriptions?
            .Where(s => !s.IsDeleted && s.Status == 1 && s.EndDate >= nowUtc)
            .OrderByDescending(s => s.EndDate)
            .FirstOrDefault();

        var plan = activeSubscription?.SubscriptionPlan;
        var planName = plan?.Name;
        if (string.Equals(planName, "Pro", StringComparison.OrdinalIgnoreCase))
        {
            return ("CAREGIVER_PRO", new SubscriptionBenefitResponse
            {
                MonthlyCareRequestLimit = 0,
                MonthlyApplicationLimit = 5,
                FeaturedBadge = true,
                SearchPriority = true,
                ListingDurationDays = 0,
                CanUseRecommendation = plan!.CanUseRecommendation
            });
        }

        if (string.Equals(planName, "Plus", StringComparison.OrdinalIgnoreCase))
        {
            return ("CAREGIVER_PLUS", new SubscriptionBenefitResponse
            {
                MonthlyCareRequestLimit = 0,
                MonthlyApplicationLimit = 3,
                FeaturedBadge = true,
                SearchPriority = false,
                ListingDurationDays = 0,
                CanUseRecommendation = plan!.CanUseRecommendation
            });
        }

        return (null, SubscriptionBenefitResponse.FreeCaregiver);
    }

    private static string GetDayLabel(int dayOfWeek) => dayOfWeek switch
    {
        0 => "Mon",
        1 => "Tue",
        2 => "Wed",
        3 => "Thu",
        4 => "Fri",
        5 => "Sat",
        6 => "Sun",
        _ => $"Day {dayOfWeek}"
    };

    private static string GetTimeSlotLabel(int timeSlot) => timeSlot switch
    {
        0 => "Morning",
        1 => "Afternoon",
        2 => "Evening",
        3 => "Night",
        _ => $"Slot {timeSlot}"
    };
}

