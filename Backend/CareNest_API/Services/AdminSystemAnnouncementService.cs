using CareNest_API.DTOs.Admin;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class AdminSystemAnnouncementService(
    ISubscriptionRepository subscriptionRepository,
    IUserRepository userRepository,
    IAuditLogService auditLogService) : IAdminSystemAnnouncementService
{
    private const string ScopePrefix = "SystemAnnouncement";

    public async Task<SystemAnnouncementListResponse> GetListAsync(SystemAnnouncementListQuery query)
    {
        if (query.Search?.Length > 100)
            throw new InvalidOperationException("Từ khóa tìm kiếm không được vượt quá 100 ký tự.");

        var page = Math.Max(1, query.Page);
        var pageSize = Math.Clamp(query.PageSize, 1, 100);
        var rows = await subscriptionRepository.getAdminNotificationRows(query.Search, query.IsArchived);
        var announcements = rows
            .Where(notification => notification.RelatedEntityId.HasValue)
            .GroupBy(notification => notification.RelatedEntityId!.Value)
            .Select(MapGroup)
            .OrderByDescending(announcement => announcement.CreatedAt)
            .ToList();

        return new SystemAnnouncementListResponse
        {
            Items = announcements
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .Select(MapListItem)
                .ToList(),
            TotalCount = announcements.Count,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<SystemAnnouncementDetailResponse?> GetDetailAsync(Guid announcementId)
    {
        var rows = await subscriptionRepository.getAdminNotificationRowsByBroadcastId(announcementId);
        return rows.Count == 0 ? null : MapDetail(MapGroup(rows));
    }

    public Task<IReadOnlyList<string>> GetTargetRolesAsync() =>
        Task.FromResult<IReadOnlyList<string>>(SystemRoles.All);

    public async Task<(bool Success, int StatusCode, string Message, SystemAnnouncementDetailResponse? Data)> CreateAsync(
        Guid adminUserId,
        CreateSystemAnnouncementRequest? request)
    {
        var validation = await ValidateCreateRequestAsync(request);
        if (!validation.Success)
            return (false, StatusCodes.Status400BadRequest, validation.Message, null);

        var recipientIds = await ResolveRecipientsAsync(validation.TargetType!, validation.TargetRole);
        if (recipientIds.Count == 0)
            return (false, StatusCodes.Status400BadRequest, "Không tìm thấy tài khoản đang hoạt động phù hợp để nhận thông báo.", null);

        var nowUtc = DateTime.UtcNow;
        var announcementId = Guid.NewGuid();
        var scope = BuildScope(validation.TargetType!, validation.TargetRole);
        foreach (var recipientId in recipientIds)
        {
            subscriptionRepository.addNotification(new Notification
            {
                Id = Guid.NewGuid(),
                UserId = recipientId,
                Title = validation.Title!,
                Content = validation.Content!,
                Type = NotificationTypes.SystemBroadcast,
                IsRead = false,
                RelatedEntityId = announcementId,
                RelatedEntityType = scope,
                CreatedAt = nowUtc,
                CreatedBy = adminUserId,
                IsDeleted = false
            });
        }

        auditLogService.Record(
            adminUserId,
            ManagerAuditActions.AnnouncementCreated,
            "SystemAnnouncement",
            announcementId,
            newValue: new
            {
                title = validation.Title,
                content = validation.Content,
                targetType = validation.TargetType,
                targetRole = validation.TargetRole,
                recipientCount = recipientIds.Count
            });
        await subscriptionRepository.saveChanges();

        return (true, StatusCodes.Status201Created, "Đã gửi thông báo hệ thống.", await GetDetailAsync(announcementId));
    }

    public async Task<(bool Success, int StatusCode, string Message, SystemAnnouncementDetailResponse? Data)> UpdateAsync(
        Guid adminUserId,
        Guid announcementId,
        UpdateSystemAnnouncementRequest? request)
    {
        var validation = ValidateContent(request?.Title, request?.Content);
        if (!validation.Success)
            return (false, StatusCodes.Status400BadRequest, validation.Message, null);

        var rows = await subscriptionRepository.getAdminNotificationRowsByBroadcastId(announcementId);
        if (rows.Count == 0)
            return (false, StatusCodes.Status404NotFound, "Không tìm thấy thông báo hệ thống.", null);

        var existing = MapGroup(rows);
        if (existing.Title == validation.Title && existing.Content == validation.Content)
            return (false, StatusCodes.Status400BadRequest, "Thông báo đang có nội dung được yêu cầu.", null);

        var nowUtc = DateTime.UtcNow;
        foreach (var row in rows)
        {
            row.Title = validation.Title!;
            row.Content = validation.Content!;
            row.UpdatedAt = nowUtc;
            row.UpdatedBy = adminUserId;
        }

        auditLogService.Record(
            adminUserId,
            ManagerAuditActions.AnnouncementUpdated,
            "SystemAnnouncement",
            announcementId,
            oldValue: new { title = existing.Title, content = existing.Content },
            newValue: new { title = validation.Title, content = validation.Content });
        await subscriptionRepository.saveChanges();

        return (true, StatusCodes.Status200OK, "Đã cập nhật thông báo hệ thống.", await GetDetailAsync(announcementId));
    }

    public async Task<(bool Success, int StatusCode, string Message)> UpdateStatusAsync(
        Guid adminUserId,
        Guid announcementId,
        UpdateSystemAnnouncementStatusRequest? request)
    {
        if (request == null || string.IsNullOrWhiteSpace(request.Reason) || request.Reason.Trim().Length > 500)
            return (false, StatusCodes.Status400BadRequest, "Lý do là bắt buộc và không được vượt quá 500 ký tự.");

        var rows = await subscriptionRepository.getAdminNotificationRowsByBroadcastId(announcementId);
        if (rows.Count == 0)
            return (false, StatusCodes.Status404NotFound, "Không tìm thấy thông báo hệ thống.");

        var currentIsArchived = rows.All(row => row.IsDeleted);
        if (currentIsArchived == request.IsArchived)
            return (false, StatusCodes.Status400BadRequest, "Thông báo đang ở trạng thái được yêu cầu.");

        var nowUtc = DateTime.UtcNow;
        foreach (var row in rows)
        {
            row.IsDeleted = request.IsArchived;
            row.UpdatedAt = nowUtc;
            row.UpdatedBy = adminUserId;
        }

        auditLogService.Record(
            adminUserId,
            ManagerAuditActions.AnnouncementStatusChanged,
            "SystemAnnouncement",
            announcementId,
            oldValue: new { isArchived = currentIsArchived },
            newValue: new { isArchived = request.IsArchived, reason = request.Reason.Trim() });
        await subscriptionRepository.saveChanges();

        return (true, StatusCodes.Status200OK,
            request.IsArchived ? "Đã ẩn thông báo hệ thống." : "Đã khôi phục thông báo hệ thống.");
    }

    private async Task<(bool Success, string Message, string? Title, string? Content, string? TargetType, string? TargetRole)>
        ValidateCreateRequestAsync(CreateSystemAnnouncementRequest? request)
    {
        if (request == null)
            return (false, "Dữ liệu thông báo là bắt buộc.", null, null, null, null);

        var contentValidation = ValidateContent(request.Title, request.Content);
        if (!contentValidation.Success)
            return (false, contentValidation.Message, null, null, null, null);

        var targetType = request.TargetType?.Trim();
        if (string.Equals(targetType, "All", StringComparison.OrdinalIgnoreCase))
        {
            if (!string.IsNullOrWhiteSpace(request.TargetRole))
                return (false, "Target role chỉ được dùng khi gửi theo role.", null, null, null, null);
            return (true, string.Empty, contentValidation.Title, contentValidation.Content, "All", null);
        }

        if (!string.Equals(targetType, "Role", StringComparison.OrdinalIgnoreCase))
            return (false, "Target type chỉ được là All hoặc Role.", null, null, null, null);

        if (string.IsNullOrWhiteSpace(request.TargetRole))
            return (false, "Target role là bắt buộc khi gửi theo role.", null, null, null, null);

        var roles = await GetTargetRolesAsync();
        var targetRole = roles.FirstOrDefault(role =>
            string.Equals(role, request.TargetRole.Trim(), StringComparison.OrdinalIgnoreCase));
        return targetRole == null
            ? (false, "Role nhận thông báo không hợp lệ.", null, null, null, null)
            : (true, string.Empty, contentValidation.Title, contentValidation.Content, "Role", targetRole);
    }

    private async Task<List<Guid>> ResolveRecipientsAsync(string targetType, string? targetRole)
    {
        if (targetType == "Role")
            return await userRepository.GetActiveUserIdsByRoleAsync(targetRole!);

        var targetRoles = await GetTargetRolesAsync();
        return await userRepository.GetActiveUserIdsByRolesAsync(targetRoles);
    }

    private static (bool Success, string Message, string? Title, string? Content) ValidateContent(string? title, string? content)
    {
        var normalizedTitle = title?.Trim();
        var normalizedContent = content?.Trim();
        if (string.IsNullOrWhiteSpace(normalizedTitle) || normalizedTitle.Length is < 2 or > 200)
            return (false, "Tiêu đề phải có từ 2 đến 200 ký tự.", null, null);
        if (string.IsNullOrWhiteSpace(normalizedContent) || normalizedContent.Length is < 2 or > 1000)
            return (false, "Nội dung phải có từ 2 đến 1000 ký tự.", null, null);
        return (true, string.Empty, normalizedTitle, normalizedContent);
    }

    private static string BuildScope(string targetType, string? targetRole) =>
        targetType == "Role" ? $"{ScopePrefix}:Role:{targetRole}" : $"{ScopePrefix}:All";

    private static (string TargetType, string? TargetRole) ParseScope(string? relatedEntityType)
    {
        var parts = relatedEntityType?.Split(':', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries) ?? [];
        return parts.Length >= 3 && string.Equals(parts[1], "Role", StringComparison.OrdinalIgnoreCase)
            ? ("Role", parts[2])
            : ("All", null);
    }

    private static SystemAnnouncementProjection MapGroup(IEnumerable<Notification> source)
    {
        var rows = source.ToList();
        var sample = rows.OrderByDescending(row => row.UpdatedAt ?? row.CreatedAt).First();
        var scope = ParseScope(sample.RelatedEntityType);
        return new SystemAnnouncementProjection(
            sample.RelatedEntityId!.Value,
            sample.Title,
            sample.Content,
            scope.TargetType,
            scope.TargetRole,
            rows.All(row => row.IsDeleted),
            rows.Count,
            rows.Count(row => row.IsRead),
            rows.Count(row => !row.IsRead),
            rows.Min(row => row.CreatedAt),
            rows.Max(row => row.UpdatedAt),
            sample.CreatedBy,
            rows.OrderByDescending(row => row.UpdatedAt ?? DateTime.MinValue).Select(row => row.UpdatedBy).FirstOrDefault());
    }

    private static SystemAnnouncementListItemResponse MapListItem(SystemAnnouncementProjection announcement) => new()
    {
        Id = announcement.Id,
        Title = announcement.Title,
        ContentPreview = announcement.Content.Length <= 120 ? announcement.Content : $"{announcement.Content[..117]}...",
        TargetType = announcement.TargetType,
        TargetRole = announcement.TargetRole,
        IsArchived = announcement.IsArchived,
        RecipientCount = announcement.RecipientCount,
        ReadCount = announcement.ReadCount,
        UnreadCount = announcement.UnreadCount,
        CreatedAt = announcement.CreatedAt,
        UpdatedAt = announcement.UpdatedAt
    };

    private static SystemAnnouncementDetailResponse MapDetail(SystemAnnouncementProjection announcement) => new()
    {
        Id = announcement.Id,
        Title = announcement.Title,
        ContentPreview = announcement.Content.Length <= 120 ? announcement.Content : $"{announcement.Content[..117]}...",
        Content = announcement.Content,
        TargetType = announcement.TargetType,
        TargetRole = announcement.TargetRole,
        IsArchived = announcement.IsArchived,
        RecipientCount = announcement.RecipientCount,
        ReadCount = announcement.ReadCount,
        UnreadCount = announcement.UnreadCount,
        CreatedAt = announcement.CreatedAt,
        UpdatedAt = announcement.UpdatedAt,
        CreatedBy = announcement.CreatedBy,
        UpdatedBy = announcement.UpdatedBy
    };

    private sealed record SystemAnnouncementProjection(
        Guid Id,
        string Title,
        string Content,
        string TargetType,
        string? TargetRole,
        bool IsArchived,
        int RecipientCount,
        int ReadCount,
        int UnreadCount,
        DateTime CreatedAt,
        DateTime? UpdatedAt,
        Guid? CreatedBy,
        Guid? UpdatedBy);
}
