using CareNest_API.DTOs.CareRequest;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CareRequestService : ICareRequestService
{
    private readonly ICareRepository _careRepository;
    private readonly IProfileService _profileService;
    private readonly ISubscriptionService _subscriptionService;
    private readonly IGeocodingService _geocodingService;
    private readonly ILocationService _locationService;
    private readonly INotificationService _notificationService;

    public CareRequestService(
        ICareRepository careRepository,
        IProfileService profileService,
        ISubscriptionService subscriptionService,
        IGeocodingService geocodingService,
        ILocationService locationService,
        INotificationService notificationService)
    {
        _careRepository = careRepository;
        _profileService = profileService;
        _subscriptionService = subscriptionService;
        _geocodingService = geocodingService;
        _locationService = locationService;
        _notificationService = notificationService;
    }

    public async Task<IReadOnlyList<CareRequestResponse>> GetMyCareRequestsAsync(Guid userId)
    {
        var family = await GetFamilyAsync(userId);
        var requests = await _careRepository.getListRequests(family.Id);
        return requests.Select(Map).ToList();
    }

    public async Task<CareRequestPrefillResponse> GetPrefillAsync(Guid userId)
    {
        var family = await GetFamilyAsync(userId);
        var snapshot = await _careRepository.getFamilyProfileSnapshot(family.Id)
            ?? throw new InvalidOperationException("Không tìm thấy hồ sơ Family.");
        var skills = await _careRepository.getActiveSkills();

        return new CareRequestPrefillResponse
        {
            FamilyProfileId = snapshot.Id,
            FamilyName = $"{snapshot.User.FirstName} {snapshot.User.LastName}".Trim(),
            Elders = snapshot.ElderProfiles.Select(elder => new CareRequestElderResponse
            {
                Id = elder.Id,
                Characteristic = elder.Characteristic,
                SpecialNeeds = elder.SpecialNeeds,
                Notes = elder.Notes,
                ElderCareLevel = elder.ElderCareLevel
            }).ToList(),
            Skills = skills.Select(skill => new CareRequestSkillOptionResponse
            {
                Id = skill.Id,
                Name = skill.Name,
                Category = skill.Category
            }).ToList()
        };
    }

    public async Task<CareRequestResponse> GetDetailAsync(Guid userId, Guid careRequestId)
    {
        var family = await GetFamilyAsync(userId);
        var careRequest = await GetOwnedCareRequestAsync(careRequestId, family.Id);
        return Map(careRequest);
    }

    public async Task<Guid> CreateAsync(
        Guid userId,
        CreateCareRequestRequest request,
        CancellationToken cancellationToken = default)
    {
        var family = await GetFamilyAsync(userId);
        await ValidateRequestAsync(family.Id, request, cancellationToken);

        var benefits = await _subscriptionService.getBenefitsForFamilyProfile(family.Id);
        var createdThisMonth = await _careRepository.countCareRequestsInCurrentMonth(family.Id);
        if (benefits.MonthlyCareRequestLimit > 0 && createdThisMonth >= benefits.MonthlyCareRequestLimit)
            throw new InvalidOperationException("Bạn đã đạt giới hạn số yêu cầu chăm sóc được tạo trong tháng theo gói hiện tại.");

        var now = DateTime.UtcNow;
        var careRequest = CreateEntity(family.Id, userId, request, now);
        await ApplyCoordinatesAsync(careRequest, request, cancellationToken);
        await _careRepository.CreateFamilyCareRequestAsync(careRequest);

        await _notificationService.createNotificationForModerators(
            "Yêu cầu chăm sóc mới chờ duyệt",
            $"Family vừa tạo yêu cầu chăm sóc \"{careRequest.Title}\".",
            NotificationTypes.CareRequestPending,
            careRequest.Id,
            "CareRequest",
            userId);

        return careRequest.Id;
    }

    public async Task UpdateAsync(
        Guid userId,
        Guid careRequestId,
        UpdateCareRequestRequest request,
        CancellationToken cancellationToken = default)
    {
        var family = await GetFamilyAsync(userId);
        var careRequest = await GetOwnedCareRequestAsync(careRequestId, family.Id);
        await ValidateRequestAsync(family.Id, request, cancellationToken);

        var now = DateTime.UtcNow;
        var originalCoordinates = (careRequest.Latitude, careRequest.Longitude);
        var addressChanged = !HasSameAddress(careRequest, request);
        ApplyEditableFields(careRequest, request, userId, now);
        await ApplyCoordinatesAsync(
            careRequest,
            request,
            cancellationToken,
            preserveCoordinates: addressChanged ? null : originalCoordinates);

        var requirements = CreateRequirements(careRequest.Id, request.Requirements, userId, now);
        var schedules = CreateSchedules(careRequest.Id, request.ScheduleSlots, userId, now);
        await _careRepository.ReplaceFamilyCareRequestDetailsAsync(careRequest, requirements, schedules);

        await _notificationService.createNotificationForModerators(
            "Yêu cầu chăm sóc được cập nhật",
            $"Family đã cập nhật yêu cầu chăm sóc \"{careRequest.Title}\" và yêu cầu cần được duyệt lại.",
            NotificationTypes.CareRequestPending,
            careRequest.Id,
            "CareRequest",
            userId);
    }

    public async Task DeleteAsync(Guid userId, Guid careRequestId)
    {
        var family = await GetFamilyAsync(userId);
        var careRequest = await GetOwnedCareRequestAsync(careRequestId, family.Id);
        await _careRepository.deleteCareRequest(careRequest);
    }

    public async Task<bool> ToggleVisibilityAsync(Guid userId, Guid careRequestId)
    {
        var family = await GetFamilyAsync(userId);
        var careRequest = await GetOwnedCareRequestAsync(careRequestId, family.Id);
        if (careRequest.ModerationStatus != (int)CareRequestModerationStatus.Approved)
            throw new InvalidOperationException("Chỉ yêu cầu đã được duyệt mới có thể thay đổi trạng thái hiển thị.");
        if (careRequest.Status == (int)CareRequestStatus.Expired)
            throw new InvalidOperationException("Yêu cầu chăm sóc đã hết hạn.");

        var now = DateTime.UtcNow;
        if (careRequest.Status == (int)CareRequestStatus.Public)
        {
            careRequest.Status = (int)CareRequestStatus.Hidden;
            careRequest.ClosedAt = now;
        }
        else
        {
            if (careRequest.ExpiresAt.HasValue && careRequest.ExpiresAt.Value < now)
                throw new InvalidOperationException("Yêu cầu chăm sóc đã hết hạn và không thể hiển thị lại.");

            if (!careRequest.ExpiresAt.HasValue)
            {
                var benefits = await _subscriptionService.getBenefitsForFamilyProfile(family.Id);
                careRequest.PublishedAt ??= now;
                careRequest.ExpiresAt = now.AddDays(Math.Max(1, benefits.ListingDurationDays));
            }

            careRequest.Status = (int)CareRequestStatus.Public;
            careRequest.ClosedAt = null;
        }

        careRequest.UpdatedAt = now;
        careRequest.UpdatedBy = userId;
        await _careRepository.updateCareRequest(careRequest);
        return careRequest.Status == (int)CareRequestStatus.Public;
    }

    private async Task<FamilyProfile> GetFamilyAsync(Guid userId) =>
        await _profileService.GetFamilyProfileByUserIdAsync(userId)
        ?? throw new UnauthorizedAccessException("Chức năng này chỉ dành cho Family đã hoàn tất hồ sơ.");

    private async Task<CareRequest> GetOwnedCareRequestAsync(Guid careRequestId, Guid familyProfileId) =>
        await _careRepository.GetFamilyCareRequestAsync(careRequestId, familyProfileId)
        ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu chăm sóc hoặc bạn không có quyền truy cập.");

    private async Task ValidateRequestAsync(
        Guid familyProfileId,
        CreateCareRequestRequest request,
        CancellationToken cancellationToken)
    {
        var rateError = CareRequestRateValidationRules.GetFirstError(
            request.RateMin,
            request.RateMax,
            request.RateType,
            request.RateNegotiable);
        if (rateError is not null)
            throw new InvalidOperationException(rateError);
        if (request.MinCaregiverAge.HasValue && request.MaxCaregiverAge.HasValue &&
            request.MinCaregiverAge.Value > request.MaxCaregiverAge.Value)
        {
            throw new InvalidOperationException("Độ tuổi tối thiểu không được lớn hơn độ tuổi tối đa.");
        }
        if (request.Requirements.Select(requirement => requirement.SkillId).Distinct().Count() != request.Requirements.Count)
            throw new InvalidOperationException("Kỹ năng không được trùng lặp.");
        if (request.ScheduleSlots.Select(slot => new { slot.DayOfWeek, slot.TimeSlot }).Distinct().Count() != request.ScheduleSlots.Count)
            throw new InvalidOperationException("Khung giờ chăm sóc không được trùng lặp.");
        if (request.Latitude.HasValue != request.Longitude.HasValue)
            throw new InvalidOperationException("Vui lòng cung cấp đầy đủ kinh độ và vĩ độ.");
        if (request.Latitude is < 7m or > 24m || request.Longitude is < 101m or > 111m)
            throw new InvalidOperationException("Tọa độ phải nằm trong phạm vi Việt Nam.");

        var family = await _careRepository.getFamilyProfileSnapshot(familyProfileId)
            ?? throw new InvalidOperationException("Không tìm thấy hồ sơ Family.");
        if (!family.ElderProfiles.Any(elder => elder.Id == request.ElderProfileId))
            throw new InvalidOperationException("Người cao tuổi không thuộc hồ sơ Family hiện tại.");

        var activeSkills = await _careRepository.GetActiveSkillsByIdsAsync(request.Requirements.Select(requirement => requirement.SkillId));
        if (activeSkills.Count != request.Requirements.Count)
            throw new InvalidOperationException("Có kỹ năng không tồn tại hoặc đã ngừng hoạt động.");

        cancellationToken.ThrowIfCancellationRequested();
    }

    private CareRequest CreateEntity(Guid familyProfileId, Guid userId, CreateCareRequestRequest request, DateTime now)
    {
        var careRequest = new CareRequest
        {
            Id = Guid.NewGuid(),
            FamilyProfileId = familyProfileId,
            ElderProfileId = request.ElderProfileId,
            Title = request.Title.Trim(),
            Description = request.Description.Trim(),
            CareType = request.CareType,
            RateMin = request.RateMin,
            RateMax = request.RateMax,
            RateType = request.RateType,
            RateNegotiable = request.RateNegotiable,
            NumberOfElders = request.NumberOfElders,
            Location = NormalizeOptional(request.Location),
            City = NormalizeOptional(request.City),
            District = NormalizeOptional(request.District),
            MinCaregiverAge = request.MinCaregiverAge,
            MaxCaregiverAge = request.MaxCaregiverAge,
            Status = request.Status,
            ModerationStatus = (int)CareRequestModerationStatus.Pending,
            CreatedAt = now,
            CreatedBy = userId,
            IsDeleted = false
        };

        AddRequirementsAndSchedules(careRequest, request, userId, now);
        return careRequest;
    }

    private void ApplyEditableFields(CareRequest careRequest, UpdateCareRequestRequest request, Guid userId, DateTime now)
    {
        careRequest.ElderProfileId = request.ElderProfileId;
        careRequest.Title = request.Title.Trim();
        careRequest.Description = request.Description.Trim();
        careRequest.CareType = request.CareType;
        careRequest.RateMin = request.RateMin;
        careRequest.RateMax = request.RateMax;
        careRequest.RateType = request.RateType;
        careRequest.RateNegotiable = request.RateNegotiable;
        careRequest.NumberOfElders = request.NumberOfElders;
        careRequest.Location = NormalizeOptional(request.Location);
        careRequest.City = NormalizeOptional(request.City);
        careRequest.District = NormalizeOptional(request.District);
        careRequest.MinCaregiverAge = request.MinCaregiverAge;
        careRequest.MaxCaregiverAge = request.MaxCaregiverAge;
        careRequest.Status = request.Status;
        careRequest.ModerationStatus = (int)CareRequestModerationStatus.Pending;
        careRequest.ModerationNote = null;
        careRequest.ModeratedAt = null;
        careRequest.ModeratedBy = null;
        careRequest.PublishedAt = null;
        careRequest.ExpiresAt = null;
        careRequest.ClosedAt = null;
        careRequest.Embedding = null;
        careRequest.EmbeddingUpdatedAt = null;
        careRequest.UpdatedAt = now;
        careRequest.UpdatedBy = userId;
    }

    private static void AddRequirementsAndSchedules(CareRequest careRequest, CreateCareRequestRequest request, Guid userId, DateTime now)
    {
        foreach (var requirement in CreateRequirements(careRequest.Id, request.Requirements, userId, now))
            careRequest.CareRequirements.Add(requirement);

        foreach (var schedule in CreateSchedules(careRequest.Id, request.ScheduleSlots, userId, now))
            careRequest.CareScheduleRequirements.Add(schedule);
    }

    private static List<CareRequirement> CreateRequirements(
        Guid careRequestId,
        IEnumerable<CareRequirementRequest> requirements,
        Guid userId,
        DateTime now) =>
        requirements.Select(requirement => new CareRequirement
        {
            Id = Guid.NewGuid(),
            CareRequestId = careRequestId,
            SkillId = requirement.SkillId,
            IsRequired = requirement.IsRequired,
            MinProficiencyLevel = requirement.MinProficiencyLevel,
            CreatedAt = now,
            CreatedBy = userId,
            IsDeleted = false
        }).ToList();

    private static List<CareScheduleRequirement> CreateSchedules(
        Guid careRequestId,
        IEnumerable<CareRequestScheduleSlotRequest> schedules,
        Guid userId,
        DateTime now) =>
        schedules.Select(slot => new CareScheduleRequirement
        {
            Id = Guid.NewGuid(),
            CareRequestId = careRequestId,
            DayOfWeek = slot.DayOfWeek,
            TimeSlot = slot.TimeSlot,
            IsRequired = slot.IsRequired,
            CreatedAt = now,
            CreatedBy = userId,
            IsDeleted = false
        }).ToList();

    private async Task ApplyCoordinatesAsync(
        CareRequest careRequest,
        CreateCareRequestRequest request,
        CancellationToken cancellationToken,
        (decimal? Latitude, decimal? Longitude)? preserveCoordinates = null)
    {
        if (request.Latitude.HasValue && request.Longitude.HasValue)
        {
            careRequest.Latitude = request.Latitude;
            careRequest.Longitude = request.Longitude;
            return;
        }

        var localCoordinates = await ResolveLocationTreeCoordinatesAsync(
            careRequest.City,
            careRequest.District,
            cancellationToken);
        if (localCoordinates.HasValue)
        {
            careRequest.Latitude = localCoordinates.Value.Latitude;
            careRequest.Longitude = localCoordinates.Value.Longitude;
            return;
        }

        if (string.IsNullOrWhiteSpace(careRequest.Location) &&
            string.IsNullOrWhiteSpace(careRequest.City) &&
            string.IsNullOrWhiteSpace(careRequest.District))
        {
            careRequest.Latitude = null;
            careRequest.Longitude = null;
            return;
        }

        var coordinates = await _geocodingService.GeocodeAsync(
            careRequest.Location,
            careRequest.City,
            careRequest.District,
            cancellationToken);
        if (coordinates.HasValue)
        {
            careRequest.Latitude = coordinates.Value.Lat;
            careRequest.Longitude = coordinates.Value.Lng;
            return;
        }

        if (preserveCoordinates is { Latitude: not null, Longitude: not null })
        {
            careRequest.Latitude = preserveCoordinates.Value.Latitude;
            careRequest.Longitude = preserveCoordinates.Value.Longitude;
            return;
        }

        throw new InvalidOperationException(
            "Không thể xác định tọa độ cho khu vực đã chọn. Vui lòng chọn lại tỉnh/thành phố và phường/xã.");
    }

    private async Task<(decimal Latitude, decimal Longitude)?> ResolveLocationTreeCoordinatesAsync(
        string? city,
        string? district,
        CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(city))
            return null;

        var locations = await _locationService.GetLocationTreeAsync(cancellationToken);
        var province = locations.FirstOrDefault(item =>
            string.Equals(item.Name, city.Trim(), StringComparison.OrdinalIgnoreCase));
        if (province is null)
            return null;

        var matchedDistrict = string.IsNullOrWhiteSpace(district)
            ? null
            : province.Districts.FirstOrDefault(item =>
                string.Equals(item.Name, district.Trim(), StringComparison.OrdinalIgnoreCase));
        var latitude = matchedDistrict?.Latitude ?? province.Latitude;
        var longitude = matchedDistrict?.Longitude ?? province.Longitude;
        return latitude.HasValue && longitude.HasValue
            ? (latitude.Value, longitude.Value)
            : null;
    }

    private static bool HasSameAddress(CareRequest careRequest, CreateCareRequestRequest request) =>
        string.Equals(NormalizeOptional(careRequest.Location), NormalizeOptional(request.Location), StringComparison.Ordinal) &&
        string.Equals(NormalizeOptional(careRequest.City), NormalizeOptional(request.City), StringComparison.Ordinal) &&
        string.Equals(NormalizeOptional(careRequest.District), NormalizeOptional(request.District), StringComparison.Ordinal);

    private static CareRequestResponse Map(CareRequest request) => new()
    {
        Id = request.Id,
        FamilyProfileId = request.FamilyProfileId,
        ElderProfileId = request.ElderProfileId,
        Title = request.Title,
        Description = request.Description,
        CareType = request.CareType,
        RateMin = request.RateMin,
        RateMax = request.RateMax,
        RateType = request.RateType,
        RateNegotiable = request.RateNegotiable,
        NumberOfElders = request.NumberOfElders,
        Location = request.Location,
        City = request.City,
        District = request.District,
        Latitude = request.Latitude,
        Longitude = request.Longitude,
        MinCaregiverAge = request.MinCaregiverAge,
        MaxCaregiverAge = request.MaxCaregiverAge,
        Status = request.Status,
        ModerationStatus = request.ModerationStatus,
        ModerationNote = request.ModerationNote,
        PublishedAt = request.PublishedAt,
        ExpiresAt = request.ExpiresAt,
        ClosedAt = request.ClosedAt,
        CreatedAt = request.CreatedAt,
        ApplicationCount = request.CareApplications.Count(application => !application.IsDeleted),
        Requirements = request.CareRequirements.Where(requirement => !requirement.IsDeleted).Select(requirement => new CareRequestSkillResponse
        {
            SkillId = requirement.SkillId,
            SkillName = requirement.Skill.Name,
            IsRequired = requirement.IsRequired,
            MinProficiencyLevel = requirement.MinProficiencyLevel
        }).ToList(),
        ScheduleSlots = request.CareScheduleRequirements.Where(schedule => !schedule.IsDeleted).Select(schedule => new CareRequestScheduleSlotResponse
        {
            DayOfWeek = schedule.DayOfWeek,
            TimeSlot = schedule.TimeSlot,
            IsRequired = schedule.IsRequired
        }).ToList()
    };

    private static string? NormalizeOptional(string? value) =>
        string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}
