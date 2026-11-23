using CareNest_API.DTOs.CareApplication;
using CareNest_API.DTOs.Communication;
using CareNest_API.DTOs.Subcription;
using CareNest_API.Enums;
using CareNest_API.Exceptions;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public class CareApplicationService : ICareApplicationService
{
    private readonly ICareApplicationRepository _repository;
    private readonly INotificationService _notificationService;
    private readonly ISubscriptionService _subscriptionService;
    private readonly IAvatarUrlResolver _avatarUrlResolver;
    private readonly ICommunicationService _communicationService;

    public CareApplicationService(
        ICareApplicationRepository repository,
        INotificationService notificationService,
        ISubscriptionService subscriptionService,
        IAvatarUrlResolver avatarUrlResolver,
        ICommunicationService communicationService)
    {
        _repository = repository;
        _notificationService = notificationService;
        _subscriptionService = subscriptionService;
        _avatarUrlResolver = avatarUrlResolver;
        _communicationService = communicationService;
    }

    public async Task<ApplyCareRequestResult> ApplyAsync(Guid userId, Guid careRequestId)
    {
        (ApplyCareRequestResult Result, string? CaregiverName, string? CareRequestTitle) outcome;
        try
        {
            outcome = await _repository.WithCaregiverApplicationLockAsync(userId,
                () => ApplyCoreAsync(userId, careRequestId));
        }
        catch (CaregiverApplicationBusyException exception)
        {
            return FailApply("APPLICATION_BUSY", exception.Message);
        }
        if (!outcome.Result.IsSuccess)
            return outcome.Result;

        var familyUserId = outcome.Result.FamilyUserId;
        if (familyUserId != Guid.Empty)
        {
            await _notificationService.createNotification(
                familyUserId,
                "Có người chăm sóc vừa ứng tuyển yêu cầu của bạn",
                $"{outcome.CaregiverName} vừa gửi đơn ứng tuyển cho yêu cầu chăm sóc \"{outcome.CareRequestTitle}\".",
                NotificationTypes.CareApplicationReceived,
                careRequestId,
                "CareRequest",
                userId);
        }

        await _notificationService.createNotification(
            userId,
            "Bạn đã gửi đơn ứng tuyển",
            $"Đơn ứng tuyển của bạn cho yêu cầu chăm sóc \"{outcome.CareRequestTitle}\" đã được gửi. Vui lòng chờ Family phản hồi.",
            NotificationTypes.CareApplicationSubmitted,
            outcome.Result.ApplicationId,
            "CareApplication",
            userId);

        return outcome.Result;
    }

    private async Task<(ApplyCareRequestResult Result, string? CaregiverName, string? CareRequestTitle)> ApplyCoreAsync(
        Guid userId, Guid careRequestId)
    {
        var caregiver = await _repository.GetCaregiverProfileWithUserAsync(userId);
        if (caregiver == null)
            return (FailApply("NOT_CAREGIVER", "Tài khoản không phải người chăm sóc."), null, null);

        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var hasApprovedCertificate = await _repository.HasApprovedCertificateAsync(caregiver.Id, today);
        var hasApprovedHealthCertificate = await _repository.HasApprovedHealthCertificateAsync(caregiver.Id, DateTime.UtcNow.Date);
        if (caregiver.VerificationStatus != (int)VerificationStatus.Approved ||
            !hasApprovedCertificate || !hasApprovedHealthCertificate)
        {
            return (FailApply(
                "MISSING_REQUIRED_VERIFICATIONS",
                "Bạn cần xác minh CCCD, giấy khám sức khỏe còn hiệu lực và ít nhất một chứng chỉ đã được duyệt trước khi ứng tuyển."), null, null);
        }

        var careRequest = await _repository.GetCareRequestForApplyAsync(careRequestId);
        if (careRequest == null)
            return (FailApply("CARE_REQUEST_NOT_FOUND", "Không tìm thấy yêu cầu chăm sóc."), null, null);

        var now = DateTime.UtcNow;
        if (careRequest.Status != (int)CareRequestStatus.Public ||
            careRequest.ModerationStatus != (int)CareRequestModerationStatus.Approved ||
            (careRequest.ExpiresAt.HasValue && careRequest.ExpiresAt.Value < now))
        {
            return (FailApply("CARE_REQUEST_NOT_OPEN", "Yêu cầu chăm sóc hiện không sẵn sàng để ứng tuyển."), null, null);
        }

        if (careRequest.FamilyProfile?.UserId == userId)
            return (FailApply("OWN_CARE_REQUEST", "Bạn không thể ứng tuyển yêu cầu chăm sóc của chính mình."), null, null);

        var existingApplication = await _repository.GetExistingApplicationAsync(careRequestId, caregiver.Id);
        var benefits = await _subscriptionService.getBenefitsForCaregiverProfile(caregiver.Id);
        var startOfMonth = new DateTime(now.Year, now.Month, 1, 0, 0, 0, DateTimeKind.Utc);
        var consumesQuota = existingApplication == null || existingApplication.CreatedAt < startOfMonth;
        if (benefits.MonthlyApplicationLimit > 0 && consumesQuota)
        {
            var appliedThisMonth = await _repository.CountMonthlyApplicationsAsync(caregiver.Id, startOfMonth);
            if (appliedThisMonth >= benefits.MonthlyApplicationLimit)
            {
                return (FailApply(
                    "MONTHLY_LIMIT_REACHED",
                    $"Bạn đã đạt giới hạn {benefits.MonthlyApplicationLimit} lượt ứng tuyển trong tháng này. Vui lòng nâng cấp gói để ứng tuyển thêm."), null, null);
            }
        }

        CareApplication application;
        var isReapplied = false;
        if (existingApplication != null)
        {
            if (existingApplication.Status != (int)CareApplicationStatus.Withdrawn)
                return (FailApply("ALREADY_APPLIED", "Bạn đã gửi đơn ứng tuyển cho yêu cầu chăm sóc này."), null, null);

            existingApplication.Status = (int)CareApplicationStatus.Pending;
            existingApplication.WithdrawnAt = null;
            existingApplication.ReviewedAt = null;
            existingApplication.RejectionReason = null;
            if (existingApplication.CreatedAt < startOfMonth)
                existingApplication.CreatedAt = now;
            existingApplication.UpdatedAt = now;
            existingApplication.UpdatedBy = userId;
            application = existingApplication;
            isReapplied = true;
        }
        else
        {
            application = new CareApplication
            {
                Id = Guid.NewGuid(),
                CareRequestId = careRequestId,
                CaregiverProfileId = caregiver.Id,
                Status = (int)CareApplicationStatus.Pending,
                CreatedAt = now,
                CreatedBy = userId,
                IsDeleted = false
            };
            _repository.AddApplication(application);
        }

        await _repository.SaveChangesAsync();

        var caregiverName = GetDisplayName(caregiver.User, "Một người chăm sóc");
        var familyUserId = careRequest.FamilyProfile?.UserId ?? Guid.Empty;

        return (new ApplyCareRequestResult
        {
            IsSuccess = true,
            Message = isReapplied
                ? "Bạn đã gửi lại đơn ứng tuyển. Vui lòng chờ Family phản hồi."
                : "Bạn đã ứng tuyển thành công. Vui lòng chờ Family phản hồi.",
            ApplicationId = application.Id,
            CareRequestId = careRequestId,
            FamilyUserId = familyUserId,
            IsReapplied = isReapplied
        }, caregiverName, careRequest.Title);
    }

    public async Task<CaregiverApplicationListResponse?> GetMyApplicationsAsync(Guid userId, int page, int pageSize)
        => await GetMyApplicationHistoryAsync(userId, new CaregiverApplicationHistoryQuery
        {
            Page = page,
            PageSize = pageSize
        });

    public async Task<CaregiverApplicationListResponse?> GetMyApplicationHistoryAsync(
        Guid userId,
        CaregiverApplicationHistoryQuery query)
    {
        if (query.Status.HasValue && !Enum.IsDefined(typeof(CareApplicationStatus), query.Status.Value))
            throw new ArgumentException("Trạng thái đơn ứng tuyển không hợp lệ.");

        var caregiver = await _repository.GetCaregiverProfileWithUserAsync(userId);
        if (caregiver == null)
            return null;

        query.Page = Math.Max(query.Page, 1);
        query.PageSize = Math.Clamp(query.PageSize, 5, 50);
        var (items, total) = await _repository.GetPagedApplicationsForCaregiverAsync(
            caregiver.Id,
            query.Status,
            query.Search,
            (query.Page - 1) * query.PageSize,
            query.PageSize);

        return new CaregiverApplicationListResponse
        {
            Total = total,
            Page = query.Page,
            PageSize = query.PageSize,
            Items = items.Select(application => new CaregiverApplicationItemResponse
            {
                Id = application.Id,
                CareRequestId = application.CareRequestId,
                FamilyUserId = application.CareRequest?.FamilyProfile?.UserId ?? Guid.Empty,
                CareRequestTitle = application.CareRequest?.Title ?? "Yêu cầu chăm sóc",
                FamilyName = GetDisplayName(application.CareRequest?.FamilyProfile?.User, "Family"),
                City = application.CareRequest?.City,
                District = application.CareRequest?.District,
                Location = application.CareRequest?.Location,
                Status = application.Status,
                StatusLabel = GetStatusLabel(application.Status),
                CanWithdraw = application.Status == (int)CareApplicationStatus.Pending,
                AppliedAt = application.CreatedAt,
                ReviewedAt = application.ReviewedAt,
                WithdrawnAt = application.WithdrawnAt,
                RejectionReason = application.RejectionReason
            }).ToList()
        };
    }

    public async Task<(bool IsSuccess, string? ErrorCode, string? Message)> WithdrawAsync(Guid userId, Guid applicationId)
    {
        var caregiverProfileId = await _repository.GetCaregiverProfileIdByUserIdAsync(userId);
        if (!caregiverProfileId.HasValue)
            return (false, "NOT_CAREGIVER", "Tài khoản không phải người chăm sóc.");

        var application = await _repository.GetApplicationForWithdrawAsync(applicationId, caregiverProfileId.Value);
        if (application == null)
            return (false, "APPLICATION_NOT_FOUND", "Không tìm thấy đơn ứng tuyển.");

        if (application.Status != (int)CareApplicationStatus.Pending)
            return (false, "APPLICATION_NOT_PENDING", "Chỉ đơn đang chờ duyệt mới có thể hủy.");

        application.Status = (int)CareApplicationStatus.Withdrawn;
        application.WithdrawnAt = DateTime.UtcNow;
        application.UpdatedAt = application.WithdrawnAt;
        application.UpdatedBy = userId;
        await _repository.SaveChangesAsync();

        return (true, null, "Bạn đã hủy đơn ứng tuyển.");
    }

    public async Task<(string? ErrorCode, string? Message, FamilyCareApplicationsResponse? Data)> GetForFamilyAsync(
        Guid userId, Guid careRequestId, int? status)
    {
        if (status.HasValue && !Enum.IsDefined(typeof(CareApplicationStatus), status.Value))
            return ("INVALID_STATUS_FILTER", "Trạng thái đơn ứng tuyển không hợp lệ.", null);

        var familyProfileId = await _repository.GetFamilyProfileIdByUserIdAsync(userId);
        if (!familyProfileId.HasValue)
            return ("NOT_FAMILY", "Tài khoản không phải Family.", null);

        var careRequest = await _repository.GetCareRequestForFamilyAsync(careRequestId, familyProfileId.Value);
        if (careRequest == null)
            return ("CARE_REQUEST_NOT_FOUND", "Không tìm thấy yêu cầu chăm sóc hoặc bạn không có quyền truy cập.", null);

        var applications = await _repository.GetApplicationsByCareRequestAsync(careRequestId, status);
        var applicationItems = applications.Select(application => new FamilyApplicationItemResponse
        {
            Id = application.Id,
            Status = application.Status,
            StatusLabel = GetStatusLabel(application.Status),
            AppliedAt = application.CreatedAt,
            ReviewedAt = application.ReviewedAt,
            WithdrawnAt = application.WithdrawnAt,
            RejectionReason = application.RejectionReason,
            CanReview = application.Status == (int)CareApplicationStatus.Pending,
            Caregiver = new CaregiverInApplicationResponse
            {
                ProfileId = application.CaregiverProfileId,
                UserId = application.CaregiverProfile.UserId,
                FullName = GetDisplayName(application.CaregiverProfile.User, "Người chăm sóc"),
                AvatarUrl = _avatarUrlResolver.Resolve(application.CaregiverProfile.User.AvatarUrl),
                PhoneNumber = application.CaregiverProfile.User.PhoneNumber,
                City = application.CaregiverProfile.User.City,
                District = application.CaregiverProfile.User.District,
                YearsOfExperience = application.CaregiverProfile.YearsOfExperience,
                ExpectedRateMin = application.CaregiverProfile.ExpectedRateMin,
                ExpectedRateMax = application.CaregiverProfile.ExpectedRateMax,
                VerificationStatus = application.CaregiverProfile.VerificationStatus
            }
        }).ToList();

        return (null, null, new FamilyCareApplicationsResponse
        {
            CareRequestId = careRequest.Id,
            CareRequestTitle = careRequest.Title,
            CareRequestStatus = careRequest.Status,
            ModerationStatus = careRequest.ModerationStatus,
            City = careRequest.City,
            District = careRequest.District,
            Location = careRequest.Location,
            CreatedAt = careRequest.CreatedAt,
            PublishedAt = careRequest.PublishedAt,
            ExpiresAt = careRequest.ExpiresAt,
            TotalApplications = applicationItems.Count,
            PendingApplications = applicationItems.Count(item => item.Status == (int)CareApplicationStatus.Pending),
            Applications = applicationItems
        });
    }

    public async Task<CaregiverApplicationRelationshipResponse?> GetFamilyRelationshipAsync(
        Guid userId,
        Guid caregiverUserId)
    {
        var familyProfileId = await _repository.GetFamilyProfileIdByUserIdAsync(userId);
        if (!familyProfileId.HasValue)
            return null;

        var hasApprovedApplication = await _repository.HasApprovedApplicationForFamilyAsync(
            familyProfileId.Value,
            caregiverUserId);

        return new CaregiverApplicationRelationshipResponse
        {
            HasApprovedApplication = hasApprovedApplication
        };
    }

    public async Task<ReviewCareApplicationResult> ReviewAsync(
        Guid userId, Guid applicationId, ReviewCareApplicationRequest? request)
    {
        if (request == null || request.Action is not 1 and not 2)
            return FailReview("INVALID_REVIEW", "Action không hợp lệ. Dùng 1 (accept) hoặc 2 (reject).");

        if (request.Action == 2 && string.IsNullOrWhiteSpace(request.RejectionReason))
            return FailReview("REJECTION_REASON_REQUIRED", "Vui lòng nhập lý do khi từ chối đơn ứng tuyển.");

        var familyProfileId = await _repository.GetFamilyProfileIdByUserIdAsync(userId);
        if (!familyProfileId.HasValue)
            return FailReview("NOT_FAMILY", "Tài khoản không phải Family.");

        var application = await _repository.GetApplicationForReviewAsync(applicationId);
        if (application == null)
            return FailReview("APPLICATION_NOT_FOUND", "Không tìm thấy đơn ứng tuyển.");

        if (application.CareRequest.IsDeleted || application.CareRequest.FamilyProfileId != familyProfileId.Value)
            return FailReview("FORBIDDEN", "Bạn không có quyền xử lý đơn ứng tuyển này.");

        if (application.Status == (int)CareApplicationStatus.Withdrawn)
            return FailReview("APPLICATION_WITHDRAWN", "Đơn ứng tuyển này đã được người chăm sóc hủy.");

        if (application.Status != (int)CareApplicationStatus.Pending)
            return FailReview("APPLICATION_ALREADY_PROCESSED", "Đơn ứng tuyển này đã được xử lý trước đó.");

        var now = DateTime.UtcNow;
        var isApproved = request.Action == 1;
        application.Status = isApproved
            ? (int)CareApplicationStatus.Approved
            : (int)CareApplicationStatus.Rejected;
        application.ReviewedAt = now;
        application.WithdrawnAt = null;
        application.RejectionReason = isApproved ? null : request.RejectionReason!.Trim();
        application.UpdatedAt = now;
        application.UpdatedBy = userId;
        await _repository.SaveChangesAsync();

        var caregiverUserId = application.CaregiverProfile.UserId;
        if (isApproved)
        {
            var conversation = await _communicationService.GetOrCreateConversationAsync(
                userId,
                caregiverUserId);
            var message = await _communicationService.SendMessageAsync(new SendMessageDto
            {
                ConversationId = conversation.Id,
                Content = $"Đơn ứng tuyển cho yêu cầu chăm sóc \"{application.CareRequest.Title}\" đã được chấp nhận. Hai bên có thể bắt đầu trao đổi.",
                MessageType = 3
            }, userId);
            await _communicationService.BroadcastPersistedMessageAsync(message.Id);
        }

        await _notificationService.createNotification(
            caregiverUserId,
            isApproved ? "Đơn ứng tuyển được chấp nhận" : "Đơn ứng tuyển bị từ chối",
            isApproved
                ? $"Family đã chấp nhận đơn ứng tuyển của bạn cho yêu cầu chăm sóc \"{application.CareRequest.Title}\"."
                : $"Family đã từ chối đơn ứng tuyển của bạn cho yêu cầu chăm sóc \"{application.CareRequest.Title}\". Lý do: {application.RejectionReason}",
            isApproved ? NotificationTypes.CareApplicationApproved : NotificationTypes.CareApplicationRejected,
            application.Id,
            "CareApplication",
            userId);

        return new ReviewCareApplicationResult
        {
            IsSuccess = true,
            Message = isApproved ? "Bạn đã chấp nhận đơn ứng tuyển." : "Bạn đã từ chối đơn ứng tuyển.",
            ApplicationId = application.Id,
            CareRequestId = application.CareRequestId,
            Status = application.Status,
            StatusLabel = GetStatusLabel(application.Status),
            ReviewedAt = application.ReviewedAt,
            RejectionReason = application.RejectionReason,
            CaregiverUserId = caregiverUserId
        };
    }

    private static ApplyCareRequestResult FailApply(string code, string message) =>
        new() { IsSuccess = false, ErrorCode = code, Message = message };

    private static ReviewCareApplicationResult FailReview(string code, string message) =>
        new() { IsSuccess = false, ErrorCode = code, Message = message };

    private static string GetStatusLabel(int status) => status switch
    {
        (int)CareApplicationStatus.Pending => "Đang chờ duyệt",
        (int)CareApplicationStatus.Approved => "Đã được chấp nhận",
        (int)CareApplicationStatus.Rejected => "Đã bị từ chối",
        (int)CareApplicationStatus.Withdrawn => "Đã hủy",
        _ => "Không xác định"
    };

    private static string GetDisplayName(User? user, string fallback)
    {
        var name = $"{user?.FirstName} {user?.LastName}".Trim();
        return string.IsNullOrWhiteSpace(name) ? fallback : name;
    }
}
