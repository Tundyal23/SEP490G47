using CareNest_API.DTOs.Verification;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class ModeratorVerificationService : IModeratorVerificationService
{
    private readonly IVerificationRepository _verificationRepository;
    private readonly IVerificationDocumentStorageService _documentStorageService;
    private readonly INotificationService _notificationService;
    private readonly IAuditLogService _auditLogService;

    public ModeratorVerificationService(
        IVerificationRepository verificationRepository,
        IVerificationDocumentStorageService documentStorageService,
        INotificationService notificationService,
        IAuditLogService auditLogService)
    {
        _verificationRepository = verificationRepository;
        _documentStorageService = documentStorageService;
        _notificationService = notificationService;
        _auditLogService = auditLogService;
    }

    public async Task<(List<ModeratorVerificationListItemResponse> Items, int TotalCount)> GetListAsync(
        int? status, int? requestType, string? search, int page, int pageSize)
    {
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 100);
        ValidateFilter(status, requestType);
        var (items, totalCount) = await _verificationRepository.GetModeratorListAsync(status, requestType, search, page, pageSize);
        return (items.Select(MapListItem).ToList(), totalCount);
    }

    public async Task<ModeratorVerificationDetailResponse> GetDetailAsync(Guid requestId)
    {
        var request = await _verificationRepository.GetRequestForModeratorAsync(requestId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu xác minh.");
        return MapDetail(request);
    }

    public Task ApproveAsync(Guid moderatorUserId, Guid requestId) =>
        ReviewAsync(moderatorUserId, requestId, approved: true, null);

    public async Task RejectAsync(Guid moderatorUserId, Guid requestId, RejectVerificationRequest request)
    {
        var reason = request.Reason?.Trim();
        if (string.IsNullOrWhiteSpace(reason) || reason.Length > 1000)
            throw new InvalidOperationException("Vui lòng nhập lý do từ chối tối đa 1000 ký tự.");
        await ReviewAsync(moderatorUserId, requestId, approved: false, reason);
    }

    private async Task ReviewAsync(Guid moderatorUserId, Guid requestId, bool approved, string? rejectionReason)
    {
        var request = await _verificationRepository.GetRequestForModeratorAsync(requestId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu xác minh.");
        if (request.Status != (int)CaregiverVerificationRequestStatus.Pending)
            throw new InvalidOperationException("Chỉ có thể xử lý yêu cầu đang chờ duyệt.");
        if (approved && request.RequestType == (int)VerificationRequestType.HealthCertificate &&
            !request.VerificationDocuments.Any(document => !document.IsDeleted &&
                document.DocumentType == (int)VerificationDocumentType.HealthCertificate &&
                document.ExpiryDate >= DateTime.UtcNow.Date))
            throw new InvalidOperationException("Giấy khám sức khỏe đã hết hiệu lực. Vui lòng từ chối và yêu cầu Caregiver gửi giấy mới.");

        var oldSnapshot = new
        {
            caregiverName = GetDisplayName(request.CaregiverProfile.User),
            request.RequestType,
            request.Status,
            request.RejectionReason
        };
        var now = DateTime.UtcNow;
        request.Status = approved
            ? (int)CaregiverVerificationRequestStatus.Approved
            : (int)CaregiverVerificationRequestStatus.Rejected;
        request.ReviewedBy = moderatorUserId;
        request.ReviewedAt = now;
        request.RejectionReason = rejectionReason;
        request.UpdatedAt = now;
        request.UpdatedBy = moderatorUserId;

        if (request.RequestType == (int)VerificationRequestType.Identity)
        {
            request.CaregiverProfile.VerificationStatus = approved
                ? (int)VerificationStatus.Approved
                : (int)VerificationStatus.Rejected;
            request.CaregiverProfile.VerifiedAt = approved ? now : null;
            request.CaregiverProfile.VerifiedBy = approved ? moderatorUserId : null;
            request.CaregiverProfile.UpdatedAt = now;
            request.CaregiverProfile.UpdatedBy = moderatorUserId;
        }
        else if (request.CaregiverCertificate != null)
        {
            request.CaregiverCertificate.VerificationStatus = approved
                ? (int)VerificationStatus.Approved
                : (int)VerificationStatus.Rejected;
            request.CaregiverCertificate.UpdatedAt = now;
            request.CaregiverCertificate.UpdatedBy = moderatorUserId;
        }

        _auditLogService.Record(
            moderatorUserId,
            approved ? ModerationAuditActions.VerificationApproved : ModerationAuditActions.VerificationRejected,
            "VerificationRequest",
            request.Id,
            oldSnapshot,
            new
            {
                caregiverName = GetDisplayName(request.CaregiverProfile.User),
                request.RequestType,
                request.Status,
                request.RejectionReason
            });
        await _verificationRepository.SaveChangesAsync();
        await _notificationService.createNotification(
            request.CaregiverProfile.UserId,
            approved ? "Yêu cầu xác minh đã được duyệt" : "Yêu cầu xác minh bị từ chối",
            approved
                ? $"Yêu cầu xác minh {GetRequestTypeLabel(request.RequestType)} của bạn đã được Moderator duyệt."
                : $"Yêu cầu xác minh {GetRequestTypeLabel(request.RequestType)} của bạn bị từ chối. Lý do: {rejectionReason}",
            approved ? NotificationTypes.VerificationRequestApproved : NotificationTypes.VerificationRequestRejected,
            request.Id,
            "VerificationRequest",
            moderatorUserId);
    }

    private static void ValidateFilter(int? status, int? requestType)
    {
        if (status.HasValue && !Enum.IsDefined(typeof(CaregiverVerificationRequestStatus), status.Value))
            throw new InvalidOperationException("Trạng thái xác minh không hợp lệ.");
        if (requestType.HasValue && !Enum.IsDefined(typeof(VerificationRequestType), requestType.Value))
            throw new InvalidOperationException("Loại yêu cầu xác minh không hợp lệ.");
    }

    private ModeratorVerificationListItemResponse MapListItem(VerificationRequest request) => new()
    {
        Id = request.Id,
        RequestType = (VerificationRequestType)request.RequestType,
        Status = (CaregiverVerificationRequestStatus)request.Status,
        CaregiverProfileId = request.CaregiverProfileId,
        CaregiverUserId = request.CaregiverProfile.UserId,
        CaregiverName = GetDisplayName(request.CaregiverProfile.User),
        CaregiverEmail = request.CaregiverProfile.User.Email,
        CertificateName = request.CaregiverCertificate?.Name,
        CreatedAt = request.CreatedAt
    };

    private ModeratorVerificationDetailResponse MapDetail(VerificationRequest request) => new()
    {
        Id = request.Id,
        RequestType = (VerificationRequestType)request.RequestType,
        Status = (CaregiverVerificationRequestStatus)request.Status,
        CaregiverCertificateId = request.CaregiverCertificateId,
        CertificateName = request.CaregiverCertificate?.Name,
        RejectionReason = request.RejectionReason,
        CreatedAt = request.CreatedAt,
        ReviewedAt = request.ReviewedAt,
        Documents = request.VerificationDocuments
            .Where(document => !document.IsDeleted)
            .OrderBy(document => document.DocumentType)
            .Select(document => new VerificationDocumentResponse
            {
                Id = document.Id,
                DocumentType = (VerificationDocumentType)document.DocumentType,
                FileName = document.FileName,
                FileSize = document.FileSize,
                ExpiryDate = document.ExpiryDate,
                DocumentUrl = _documentStorageService.CreateReadUrl(document.DocumentUrl),
                CreatedAt = document.CreatedAt
            })
            .ToList(),
        CaregiverProfileId = request.CaregiverProfileId,
        CaregiverUserId = request.CaregiverProfile.UserId,
        CaregiverName = GetDisplayName(request.CaregiverProfile.User),
        CaregiverEmail = request.CaregiverProfile.User.Email,
        CaregiverPhoneNumber = request.CaregiverProfile.User.PhoneNumber,
        ReviewedByName = request.ReviewedByNavigation == null ? null : GetDisplayName(request.ReviewedByNavigation)
    };

    private static string GetDisplayName(User user) =>
        $"{user.FirstName} {user.LastName}".Trim();

    private static string GetRequestTypeLabel(int requestType) => requestType switch
    {
        (int)VerificationRequestType.Identity => "danh tính",
        (int)VerificationRequestType.Certificate => "chứng chỉ",
        (int)VerificationRequestType.HealthCertificate => "giấy khám sức khỏe",
        _ => "hồ sơ"
    };
}
