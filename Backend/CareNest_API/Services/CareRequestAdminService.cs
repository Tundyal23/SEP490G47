using CareNest_API.DTOs.CareRequest;
using CareNest_API.DTOs.Subcription;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CareRequestAdminService : ICareRequestAdminService
{
    private readonly ICareRepository _careRepository;
    private readonly IGeocodingService _geocodingService;
    private readonly INotificationService _notificationService;
    private readonly ISubscriptionService _subscriptionService;
    private readonly IAuditLogService _auditLogService;

    public CareRequestAdminService(
        ICareRepository careRepository,
        IGeocodingService geocodingService,
        INotificationService notificationService,
        ISubscriptionService subscriptionService,
        IAuditLogService auditLogService)
    {
        _careRepository = careRepository;
        _geocodingService = geocodingService;
        _notificationService = notificationService;
        _subscriptionService = subscriptionService;
        _auditLogService = auditLogService;
    }

    public async Task<(IReadOnlyList<ModeratorCareRequestResponse> Items, int TotalCount)> GetListAsync(
        int? status, int? moderationStatus, string? search, int page, int pageSize)
    {
        page = Math.Max(page, 1);
        pageSize = Math.Clamp(pageSize, 1, 100);
        var (items, totalCount) = await _careRepository.ModeratorViewCareListAsync(status, moderationStatus, search, page, pageSize);
        return (items.Select(Map).ToList(), totalCount);
    }

    public async Task<ModeratorCareRequestResponse> GetDetailAsync(Guid careRequestId)
    {
        var careRequest = await _careRepository.ModeratorViewCareDetailAsync(careRequestId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu chăm sóc.");
        return Map(careRequest);
    }

    public async Task ReviewAsync(Guid careRequestId, Guid moderatorUserId, ModerateCareRequestRequest request)
    {
        if (request.Action is not 1 and not 2)
            throw new InvalidOperationException("Quyết định kiểm duyệt không hợp lệ.");

        if (request.Action == 2 && string.IsNullOrWhiteSpace(request.Note))
            throw new InvalidOperationException("Vui lòng nhập lý do khi từ chối yêu cầu chăm sóc.");

        var careRequest = await _careRepository.ModeratorViewCareDetailAsync(careRequestId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu chăm sóc.");
        if (careRequest.ModerationStatus != (int)CareRequestModerationStatus.Pending)
            throw new InvalidOperationException("Yêu cầu chăm sóc đã được kiểm duyệt trước đó.");

        var oldSnapshot = new
        {
            careRequest.Title,
            careRequest.Status,
            careRequest.ModerationStatus,
            careRequest.ModerationNote,
            careRequest.IsDeleted
        };
        var now = DateTime.UtcNow;
        var approved = request.Action == 1;
        careRequest.ModerationStatus = approved
            ? (int)CareRequestModerationStatus.Approved
            : (int)CareRequestModerationStatus.Rejected;
        careRequest.ModerationNote = string.IsNullOrWhiteSpace(request.Note) ? null : request.Note.Trim();
        careRequest.ModeratedAt = now;
        careRequest.ModeratedBy = moderatorUserId;
        careRequest.UpdatedAt = now;
        careRequest.UpdatedBy = moderatorUserId;

        if (approved && careRequest.Status == (int)CareRequestStatus.Public)
        {
            var benefits = await _subscriptionService.getBenefitsForFamilyProfile(careRequest.FamilyProfileId);
            careRequest.PublishedAt = now;
            careRequest.ExpiresAt = now.AddDays(Math.Max(1, benefits.ListingDurationDays));
            careRequest.ClosedAt = null;
        }
        else
        {
            careRequest.PublishedAt = null;
            careRequest.ExpiresAt = null;
            careRequest.ClosedAt = now;
        }

        _auditLogService.Record(
            moderatorUserId,
            approved ? ModerationAuditActions.CareRequestApproved : ModerationAuditActions.CareRequestRejected,
            "CareRequest",
            careRequest.Id,
            oldSnapshot,
            new
            {
                careRequest.Title,
                careRequest.Status,
                careRequest.ModerationStatus,
                careRequest.ModerationNote,
                careRequest.PublishedAt,
                careRequest.ExpiresAt,
                careRequest.IsDeleted
            });
        await _careRepository.SaveModeratedCareRequestAsync(careRequest);

        var familyUserId = careRequest.FamilyProfile.UserId;
        await _notificationService.createNotification(
            familyUserId,
            approved ? "Yêu cầu chăm sóc đã được duyệt" : "Yêu cầu chăm sóc bị từ chối",
            approved
                ? $"Yêu cầu chăm sóc \"{careRequest.Title}\" đã được Moderator duyệt."
                : $"Yêu cầu chăm sóc \"{careRequest.Title}\" đã bị từ chối. Lý do: {careRequest.ModerationNote}",
            approved ? NotificationTypes.CareRequestApproved : NotificationTypes.CareRequestRejected,
            careRequest.Id,
            "CareRequest",
            moderatorUserId);
    }

    public async Task DeactivateAsync(Guid careRequestId, Guid moderatorUserId)
    {
        var careRequest = await _careRepository.ModeratorViewCareDetailAsync(careRequestId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu chăm sóc.");

        if (careRequest.IsDeleted)
            return;

        var oldSnapshot = new
        {
            careRequest.Title,
            careRequest.Status,
            careRequest.ModerationStatus,
            careRequest.IsDeleted
        };
        var now = DateTime.UtcNow;
        careRequest.IsDeleted = true;
        careRequest.Status = (int)CareRequestStatus.Hidden;
        careRequest.ClosedAt = now;
        careRequest.UpdatedAt = now;
        careRequest.UpdatedBy = moderatorUserId;
        _auditLogService.Record(
            moderatorUserId,
            ModerationAuditActions.CareRequestDeactivated,
            "CareRequest",
            careRequest.Id,
            oldSnapshot,
            new
            {
                careRequest.Title,
                careRequest.Status,
                careRequest.ModerationStatus,
                careRequest.IsDeleted
            });
        await _careRepository.SaveChangesAsync();

        await _notificationService.createNotification(
            careRequest.FamilyProfile.UserId,
            "Yêu cầu chăm sóc đã bị vô hiệu hóa",
            $"Yêu cầu chăm sóc \"{careRequest.Title}\" đã bị Moderator vô hiệu hóa.",
            NotificationTypes.CareRequestRejected,
            careRequest.Id,
            "CareRequest",
            moderatorUserId);
    }

    public async Task RestrictReportedAsync(Guid careRequestId, Guid moderatorUserId, RestrictReportedCareRequestRequest request)
    {
        if (request.Action is not 1 and not 2)
            throw new InvalidOperationException("Hành động xử lý bài đăng không hợp lệ.");
        var reason = request.Reason?.Trim();
        if (string.IsNullOrWhiteSpace(reason) || reason.Length is < 5 or > 500)
            throw new InvalidOperationException("Lý do xử lý phải từ 5 đến 500 ký tự.");

        var careRequest = await _careRepository.ModeratorViewCareDetailAsync(careRequestId)
            ?? throw new KeyNotFoundException("Không tìm thấy bài đăng chăm sóc.");
        if (careRequest.IsDeleted)
            throw new InvalidOperationException("Bài đăng đã bị khóa hoặc xóa trước đó.");
        if (request.Action == 1 && careRequest.ModerationStatus != (int)CareRequestModerationStatus.Approved)
            throw new InvalidOperationException("Chỉ có thể ẩn bài đăng đã được duyệt.");

        var oldSnapshot = new
        {
            careRequest.Title,
            careRequest.Status,
            careRequest.ModerationStatus,
            careRequest.ModerationNote,
            careRequest.IsDeleted
        };
        var now = DateTime.UtcNow;
        var locked = request.Action == 2;
        careRequest.Status = (int)CareRequestStatus.Hidden;
        careRequest.ModerationStatus = (int)CareRequestModerationStatus.Rejected;
        careRequest.ModerationNote = reason;
        careRequest.ModeratedAt = now;
        careRequest.ModeratedBy = moderatorUserId;
        careRequest.ClosedAt = now;
        careRequest.IsDeleted = locked;
        careRequest.UpdatedAt = now;
        careRequest.UpdatedBy = moderatorUserId;

        _auditLogService.Record(
            moderatorUserId,
            locked ? ModerationAuditActions.CareRequestDeactivated : ModerationAuditActions.CareRequestHidden,
            "CareRequest",
            careRequest.Id,
            oldSnapshot,
            new
            {
                careRequest.Title,
                careRequest.Status,
                careRequest.ModerationStatus,
                careRequest.ModerationNote,
                careRequest.IsDeleted
            });
        await _careRepository.SaveModeratedCareRequestAsync(careRequest);

        await _notificationService.createNotification(
            careRequest.FamilyProfile.UserId,
            locked ? "Bài đăng chăm sóc đã bị khóa" : "Bài đăng chăm sóc đã bị ẩn",
            $"Bài đăng chăm sóc \"{careRequest.Title}\" đã bị Moderator {(locked ? "khóa" : "ẩn")}. Lý do: {reason}",
            NotificationTypes.CareRequestRejected,
            careRequest.Id,
            "CareRequest",
            moderatorUserId);
    }

    public async Task<BackfillCareCoordinatesResult> BackfillCoordinatesAsync(
        BackfillCareCoordinatesRequest request, Guid actorUserId, CancellationToken cancellationToken)
    {
        var careRequests = await _careRepository.GetCaresForCoordinateBackfillAsync(request.CreatedBeforeUtc, request.MaxItems);
        var result = new BackfillCareCoordinatesResult { DryRun = request.DryRun, ScannedCount = careRequests.Count };
        var items = new List<BackfillCareCoordinateItemResult>();

        foreach (var careRequest in careRequests)
        {
            cancellationToken.ThrowIfCancellationRequested();
            if (!request.ForceGeocode && !NeedsBackfill(careRequest.Latitude, careRequest.Longitude))
                continue;

            result.CandidateCount++;
            var item = new BackfillCareCoordinateItemResult
            {
                CareRequestId = careRequest.Id,
                Title = careRequest.Title,
                OldLatitude = careRequest.Latitude,
                OldLongitude = careRequest.Longitude
            };

            if (request.DryRun)
            {
                item.Action = HasAddress(careRequest) ? "would_geocode" : "would_skip";
                item.Message = HasAddress(careRequest) ? "Sẽ geocode từ địa chỉ." : "Không đủ dữ liệu địa chỉ.";
                if (!HasAddress(careRequest)) result.FailedCount++;
                items.Add(item);
                continue;
            }

            var coordinates = HasAddress(careRequest)
                ? await _geocodingService.GeocodeAsync(careRequest.Location, careRequest.City, careRequest.District, cancellationToken)
                : null;
            if (!coordinates.HasValue)
            {
                item.Action = "skipped";
                item.Message = HasAddress(careRequest) ? "Không tìm thấy tọa độ hợp lệ." : "Không đủ dữ liệu địa chỉ.";
                result.FailedCount++;
                items.Add(item);
                continue;
            }

            careRequest.Latitude = coordinates.Value.Lat;
            careRequest.Longitude = coordinates.Value.Lng;
            careRequest.UpdatedAt = DateTime.UtcNow;
            careRequest.UpdatedBy = actorUserId;
            item.NewLatitude = careRequest.Latitude;
            item.NewLongitude = careRequest.Longitude;
            item.Action = "geocoded";
            item.Message = "Đã cập nhật tọa độ từ địa chỉ.";
            result.UpdatedCount++;
            result.GeocodedCount++;
            items.Add(item);

            if (request.DelayMs > 0)
                await Task.Delay(Math.Clamp(request.DelayMs, 0, 5000), cancellationToken);
        }

        if (!request.DryRun && result.UpdatedCount > 0)
            await _careRepository.SaveChangesAsync();

        result.Items = items;
        return result;
    }

    private static bool HasAddress(CareRequest request) =>
        !string.IsNullOrWhiteSpace(request.Location) ||
        !string.IsNullOrWhiteSpace(request.City) ||
        !string.IsNullOrWhiteSpace(request.District);

    private static bool NeedsBackfill(decimal? latitude, decimal? longitude) =>
        !latitude.HasValue || !longitude.HasValue ||
        latitude is < 7m or > 24m || longitude is < 101m or > 111m;

    private static ModeratorCareRequestResponse Map(CareRequest request) => new()
    {
        Id = request.Id,
        Title = request.Title,
        Description = request.Description,
        FamilyName = $"{request.FamilyProfile.User.FirstName} {request.FamilyProfile.User.LastName}".Trim(),
        FamilyUserId = request.FamilyProfile.UserId,
        FamilyEmail = request.FamilyProfile.User.Email,
        FamilyPhoneNumber = request.FamilyProfile.User.PhoneNumber,
        CareType = request.CareType,
        RateMin = request.RateMin,
        RateMax = request.RateMax,
        RateType = request.RateType,
        RateNegotiable = request.RateNegotiable,
        NumberOfElders = request.NumberOfElders,
        MinCaregiverAge = request.MinCaregiverAge,
        MaxCaregiverAge = request.MaxCaregiverAge,
        Status = request.Status,
        ModerationStatus = request.ModerationStatus,
        IsDeleted = request.IsDeleted,
        ModerationNote = request.ModerationNote,
        ModeratedByName = request.ModeratedByNavigation == null
            ? null
            : $"{request.ModeratedByNavigation.FirstName} {request.ModeratedByNavigation.LastName}".Trim(),
        ModeratedAt = request.ModeratedAt,
        City = request.City,
        District = request.District,
        Location = request.Location,
        Latitude = request.Latitude,
        Longitude = request.Longitude,
        CreatedAt = request.CreatedAt,
        PublishedAt = request.PublishedAt,
        ExpiresAt = request.ExpiresAt,
        ApplicationCount = request.CareApplications.Count(application => !application.IsDeleted),
        Requirements = request.CareRequirements
            .Where(requirement => !requirement.IsDeleted)
            .OrderBy(requirement => requirement.Skill.Name)
            .Select(requirement => new CareRequestSkillResponse
            {
                SkillId = requirement.SkillId,
                SkillName = requirement.Skill.Name,
                IsRequired = requirement.IsRequired,
                MinProficiencyLevel = requirement.MinProficiencyLevel
            })
            .ToList(),
        ScheduleSlots = request.CareScheduleRequirements
            .Where(schedule => !schedule.IsDeleted)
            .OrderBy(schedule => schedule.DayOfWeek)
            .ThenBy(schedule => schedule.TimeSlot)
            .Select(schedule => new CareRequestScheduleSlotResponse
            {
                DayOfWeek = schedule.DayOfWeek,
                TimeSlot = schedule.TimeSlot,
                IsRequired = schedule.IsRequired
            })
            .ToList(),
        ElderCharacteristic = request.ElderProfile?.Characteristic,
        ElderCareLevel = request.ElderProfile?.ElderCareLevel,
        ElderSpecialNeeds = request.ElderProfile?.SpecialNeeds,
        ElderNotes = request.ElderProfile?.Notes
    };
}
