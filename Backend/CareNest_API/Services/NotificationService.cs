using CareNest_API.DTOs.Notification;
using CareNest_API.Helpers;
using CareNest_API.Hubs;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.SignalR;

namespace CareNest_API.Services;
    public class NotificationService : INotificationService
{
    private const string AdminNotificationScopePrefix = "AdminNotification";
    private readonly ISubscriptionRepository _subscriptionRepo;
    private readonly IUserRepository _userRepo;
    private readonly IAuditLogService _auditLogService;
    private readonly IHubContext<NotificationHub> _notificationHub;
    private readonly ILogger<NotificationService> _logger;

    public NotificationService(
        ISubscriptionRepository subscriptionRepo,
        IUserRepository userRepo,
        IAuditLogService auditLogService,
        IHubContext<NotificationHub> notificationHub,
        ILogger<NotificationService> logger)
    {
        _subscriptionRepo = subscriptionRepo;
        _userRepo = userRepo;
        _auditLogService = auditLogService;
        _notificationHub = notificationHub;
        _logger = logger;
    }

    public async Task<NotificationListResponse> getMyNotifications(Guid userId, int page, int pageSize)
    {
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 100);

        var notifications = await _subscriptionRepo.getNotifications(userId, page, pageSize);
        var total = await _subscriptionRepo.countNotifications(userId);
        var unreadCount = await _subscriptionRepo.countUnreadNotifications(userId);
        var senderUsers = await _subscriptionRepo.getUsersByIds(
            notifications.Where(n => n.CreatedBy.HasValue).Select(n => n.CreatedBy!.Value));
        var senderMap = senderUsers.ToDictionary(u => u.Id, getDisplayName);

        return new NotificationListResponse
        {
            Total = total,
            UnreadCount = unreadCount,
            Items = notifications.Select(n => mapNotification(n, senderMap)).ToList()
        };
    }

    public async Task<int> getUnreadCount(Guid userId) =>
        await _subscriptionRepo.countUnreadNotifications(userId);

    public async Task<NotificationResponse> markAsRead(Guid userId, Guid notificationId)
    {
        var notification = await _subscriptionRepo.findNotificationById(notificationId, userId)
            ?? throw new KeyNotFoundException("Không tìm thấy thông báo cần cập nhật.");

        if (!notification.IsRead)
        {
            notification.IsRead = true;
            notification.ReadAt = DateTime.UtcNow;
            notification.UpdatedAt = DateTime.UtcNow;
            notification.UpdatedBy = userId;
            await _subscriptionRepo.saveChanges();
            await publishToUser(notification.UserId, "NotificationRead", notification.Id);
        }

        var senderMap = new Dictionary<Guid, string>();
        if (notification.CreatedBy.HasValue)
        {
            var senders = await _subscriptionRepo.getUsersByIds([notification.CreatedBy.Value]);
            senderMap = senders.ToDictionary(u => u.Id, getDisplayName);
        }

        return mapNotification(notification, senderMap);
    }

    public async Task<int> markAllAsRead(Guid userId)
    {
        var unreadNotifications = await _subscriptionRepo.getUnreadNotifications(userId);
        if (unreadNotifications.Count == 0)
            return 0;

        var nowUtc = DateTime.UtcNow;
        foreach (var notification in unreadNotifications)
        {
            notification.IsRead = true;
            notification.ReadAt = nowUtc;
            notification.UpdatedAt = nowUtc;
            notification.UpdatedBy = userId;
        }

        await _subscriptionRepo.saveChanges();
        await publishToUser(userId, "NotificationsRead");
        return unreadNotifications.Count;
    }

    public async Task<int> createSubscriptionExpiryReminders()
    {
        var createdCount = 0;
        createdCount += await createSubscriptionExpiryReminders(7);
        createdCount += await createSubscriptionExpiryReminders(3);
        return createdCount;
    }

    public virtual async Task createNotification(
        Guid userId,
        string title,
        string content,
        int type,
        Guid? relatedEntityId = null,
        string? relatedEntityType = null,
        Guid? createdBy = null)
    {
        var notificationId = await SaveNotificationAsync(
            userId, title, content, type, relatedEntityId, relatedEntityType, createdBy);
        await PublishPersistedNotificationAsync(userId, notificationId);
    }

    public async Task<Guid> SaveNotificationAsync(
        Guid userId,
        string title,
        string content,
        int type,
        Guid? relatedEntityId = null,
        string? relatedEntityType = null,
        Guid? createdBy = null)
    {
        var notification = new Notification
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            Title = title,
            Content = content,
            Type = type,
            IsRead = false,
            RelatedEntityId = relatedEntityId,
            RelatedEntityType = relatedEntityType,
            CreatedAt = DateTime.UtcNow,
            CreatedBy = createdBy,
            IsDeleted = false
        };

        _subscriptionRepo.addNotification(notification);

        await _subscriptionRepo.saveChanges();
        return notification.Id;
    }

    public Task PublishPersistedNotificationAsync(Guid userId, Guid notificationId) =>
        publishToUser(userId, "NotificationReceived", notificationId);

    public async Task createNotificationForUsers(
        IEnumerable<Guid> userIds,
        string title,
        string content,
        int type,
        Guid? relatedEntityId = null,
        string? relatedEntityType = null,
        Guid? createdBy = null)
    {
        var distinctUserIds = userIds
            .Where(id => id != Guid.Empty)
            .Distinct()
            .ToList();

        if (distinctUserIds.Count == 0)
            return;

        var notifications = new List<Notification>(distinctUserIds.Count);
        foreach (var userId in distinctUserIds)
        {
            var notification = new Notification
            {
                Id = Guid.NewGuid(),
                UserId = userId,
                Title = title,
                Content = content,
                Type = type,
                IsRead = false,
                RelatedEntityId = relatedEntityId,
                RelatedEntityType = relatedEntityType,
                CreatedAt = DateTime.UtcNow,
                CreatedBy = createdBy,
                IsDeleted = false
            };
            notifications.Add(notification);
            _subscriptionRepo.addNotification(notification);
        }

        await _subscriptionRepo.saveChanges();
        await publishCreated(notifications);
    }

    public virtual async Task createNotificationForModerators(
        string title,
        string content,
        int type,
        Guid? relatedEntityId = null,
        string? relatedEntityType = null,
        Guid? createdBy = null)
    {
        var moderatorIds = await _userRepo.GetActiveUserIdsByRoleAsync("Moderator");
        await createNotificationForUsers(
            moderatorIds,
            title,
            content,
            type,
            relatedEntityId,
            relatedEntityType,
            createdBy);
    }

    public async Task<ModeratorNotificationListResponse> getModeratorDirectNotifications(
        Guid moderatorUserId,
        int page,
        int pageSize)
    {
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 100);

        var result = await _subscriptionRepo.getModeratorDirectNotificationRows(moderatorUserId, page, pageSize);
        return new ModeratorNotificationListResponse
        {
            Items = result.Items.Select(mapModeratorNotification).ToList(),
            Page = page,
            PageSize = pageSize,
            TotalCount = result.TotalCount,
            TotalPages = result.TotalCount == 0 ? 1 : (int)Math.Ceiling(result.TotalCount / (double)pageSize)
        };
    }

    public async Task<ModeratorNotificationResponse?> getModeratorDirectNotificationDetail(
        Guid moderatorUserId,
        Guid notificationId)
    {
        var notification = await _subscriptionRepo.getModeratorDirectNotificationById(moderatorUserId, notificationId);
        return notification == null ? null : mapModeratorNotification(notification);
    }

    public async Task<ModeratorNotificationResponse> createModeratorDirectNotification(
        Guid moderatorUserId,
        SendModeratorNotificationRequest request)
    {
        var title = request.Title?.Trim() ?? string.Empty;
        var content = request.Content?.Trim() ?? string.Empty;

        if (request.RecipientUserId == Guid.Empty)
            throw new InvalidOperationException("Người nhận thông báo là bắt buộc.");
        if (request.RecipientUserId == moderatorUserId)
            throw new InvalidOperationException("Moderator không thể gửi thông báo cho chính mình.");
        if (string.IsNullOrWhiteSpace(title) || string.IsNullOrWhiteSpace(content))
            throw new InvalidOperationException("Tiêu đề và nội dung thông báo là bắt buộc.");
        if (title.Length > 200)
            throw new InvalidOperationException("Tiêu đề thông báo không được vượt quá 200 ký tự.");
        if (content.Length > 4000)
            throw new InvalidOperationException("Nội dung thông báo không được vượt quá 4000 ký tự.");

        var recipient = await _userRepo.GetUserWithRolesAsync(request.RecipientUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy người nhận thông báo.");

        if (recipient.Status != 1)
            throw new InvalidOperationException("Chỉ có thể gửi thông báo cho tài khoản đang hoạt động.");

        var recipientRoles = recipient.UserRoles
            .Where(userRole => !userRole.IsDeleted && !userRole.Role.IsDeleted)
            .Select(userRole => userRole.Role.Name)
            .Distinct()
            .ToList();
        var recipientRole = recipientRoles.FirstOrDefault(role => role is "Family" or "Caregiver");
        var hasInternalRole = recipientRoles.Any(role => role is "Admin" or "Manager" or "Moderator" or "FinanceStaff");

        if (recipientRole == null || hasInternalRole)
            throw new InvalidOperationException("Moderator chỉ có thể gửi thông báo riêng cho Family hoặc Caregiver.");

        var notification = new Notification
        {
            Id = Guid.NewGuid(),
            UserId = recipient.Id,
            Title = title,
            Content = content,
            Type = NotificationTypes.ModeratorDirectNotification,
            IsRead = false,
            CreatedAt = DateTime.UtcNow,
            CreatedBy = moderatorUserId,
            IsDeleted = false
        };

        _subscriptionRepo.addNotification(notification);
        _auditLogService.Record(
            moderatorUserId,
            ModerationAuditActions.NotificationSent,
            "Notification",
            notification.Id,
            newValue: new
            {
                recipientUserId = recipient.Id,
                recipientName = getDisplayName(recipient),
                recipientEmail = recipient.Email,
                recipientRole,
                title,
                notificationType = notification.Type
            });
        await _subscriptionRepo.saveChanges();
        await publishCreated(notification);

        notification.User = recipient;
        return mapModeratorNotification(notification);
    }

    public async Task<AdminNotificationListResponse> getAdminNotifications(string? search, bool? isDeleted, int page, int pageSize)
    {
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 100);

        var rows = await _subscriptionRepo.getAdminNotificationRows(search, isDeleted);
        var grouped = rows
            .Where(n => n.RelatedEntityId.HasValue)
            .GroupBy(n => n.RelatedEntityId!.Value)
            .Select(mapAdminNotificationGroup)
            .OrderByDescending(item => item.CreatedAt)
            .ToList();

        var totalCount = grouped.Count;
        var items = grouped
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(item => new AdminNotificationListItemResponse
            {
                Id = item.Id,
                Title = item.Title,
                ContentPreview = item.Content.Length <= 120 ? item.Content : $"{item.Content[..117]}...",
                TargetType = item.TargetType,
                TargetRole = item.TargetRole,
                IsDeleted = item.IsDeleted,
                RecipientCount = item.RecipientCount,
                CreatedAt = item.CreatedAt,
                UpdatedAt = item.UpdatedAt
            })
            .ToList();

        return new AdminNotificationListResponse
        {
            Items = items,
            Page = page,
            PageSize = pageSize,
            TotalCount = totalCount,
            TotalPages = totalCount == 0 ? 1 : (int)Math.Ceiling(totalCount / (double)pageSize)
        };
    }

    public async Task<AdminNotificationDetailResponse?> getAdminNotificationDetail(Guid broadcastId)
    {
        var rows = await _subscriptionRepo.getAdminNotificationRowsByBroadcastId(broadcastId);
        if (rows.Count == 0)
            return null;

        var group = mapAdminNotificationGroup(rows);
        return new AdminNotificationDetailResponse
        {
            Id = group.Id,
            Title = group.Title,
            Content = group.Content,
            TargetType = group.TargetType,
            TargetRole = group.TargetRole,
            IsDeleted = group.IsDeleted,
            RecipientCount = group.RecipientCount,
            CreatedAt = group.CreatedAt,
            UpdatedAt = group.UpdatedAt,
            CreatedBy = group.CreatedBy,
            UpdatedBy = group.UpdatedBy
        };
    }

    public async Task<AdminNotificationDetailResponse> createAdminNotification(Guid adminUserId, AdminNotificationUpsertRequest request)
    {
        var title = request.Title.Trim();
        var content = request.Content.Trim();
        var targetType = normalizeTargetType(request.TargetType);
        var targetRole = normalizeTargetRole(request.TargetRole);

        if (string.IsNullOrWhiteSpace(title) || string.IsNullOrWhiteSpace(content))
            throw new InvalidOperationException("Tiêu đề và nội dung thông báo là bắt buộc.");

        var recipientIds = await resolveAdminNotificationRecipients(targetType, targetRole);
        if (recipientIds.Count == 0)
            throw new InvalidOperationException("Không tìm thấy người nhận phù hợp để gửi thông báo.");

        var broadcastId = Guid.NewGuid();
        await createNotificationForUsers(
            recipientIds,
            title,
            content,
            NotificationTypes.AdminBroadcast,
            broadcastId,
            buildAdminNotificationScope(targetType, targetRole),
            adminUserId);

        return (await getAdminNotificationDetail(broadcastId))!;
    }

    public async Task<AdminNotificationDetailResponse> updateAdminNotification(
        Guid broadcastId,
        Guid adminUserId,
        AdminNotificationUpsertRequest request)
    {
        var rows = await _subscriptionRepo.getAdminNotificationRowsByBroadcastId(broadcastId);
        if (rows.Count == 0)
            throw new KeyNotFoundException("Không tìm thấy thông báo admin cần cập nhật.");

        var title = request.Title.Trim();
        var content = request.Content.Trim();

        if (string.IsNullOrWhiteSpace(title) || string.IsNullOrWhiteSpace(content))
            throw new InvalidOperationException("Tiêu đề và nội dung thông báo là bắt buộc.");

        var nowUtc = DateTime.UtcNow;
        foreach (var row in rows)
        {
            row.Title = title;
            row.Content = content;
            row.UpdatedAt = nowUtc;
            row.UpdatedBy = adminUserId;
        }

        await _subscriptionRepo.saveChanges();
        await publishUpdated(rows);
        return (await getAdminNotificationDetail(broadcastId))!;
    }

    public async Task toggleAdminNotificationStatus(Guid broadcastId, Guid adminUserId, bool isDeleted)
    {
        var rows = await _subscriptionRepo.getAdminNotificationRowsByBroadcastId(broadcastId);
        if (rows.Count == 0)
            throw new KeyNotFoundException("Không tìm thấy thông báo admin cần cập nhật.");

        var nowUtc = DateTime.UtcNow;
        foreach (var row in rows)
        {
            row.IsDeleted = isDeleted;
            row.UpdatedAt = nowUtc;
            row.UpdatedBy = adminUserId;
        }

        await _subscriptionRepo.saveChanges();
        await publishUpdated(rows);
    }

    private async Task<int> createSubscriptionExpiryReminders(int daysBeforeExpiry)
    {
        var targetDate = DateTime.UtcNow.Date.AddDays(daysBeforeExpiry);
        var subscriptions = await _subscriptionRepo.getActiveSubscriptionsExpiringOnDate(targetDate);
        if (subscriptions.Count == 0)
            return 0;

        var createdCount = 0;
        var notifications = new List<Notification>();
        foreach (var subscription in subscriptions)
        {
            var title = daysBeforeExpiry == 1
                ? "Gói subscription của bạn sẽ hết hạn sau 1 ngày"
                : $"Gói subscription của bạn sẽ hết hạn sau {daysBeforeExpiry} ngày";

            var exists = await _subscriptionRepo.hasNotificationForSubscription(subscription.UserId, subscription.Id, title);
            if (exists)
                continue;

            var planName = subscription.SubscriptionPlan?.Name ?? "hiện tại";
            var content =
                $"Gói {planName} của bạn sẽ hết hạn vào ngày {subscription.EndDate:dd/MM/yyyy}. Vui lòng gia hạn nếu bạn muốn tiếp tục sử dụng quyền lợi hiện tại.";

            var notification = new Notification
            {
                Id = Guid.NewGuid(),
                UserId = subscription.UserId,
                Title = title,
                Content = content,
                Type = NotificationTypes.SubscriptionReminder,
                IsRead = false,
                RelatedEntityId = subscription.Id,
                RelatedEntityType = "UserSubscription",
                CreatedAt = DateTime.UtcNow,
                CreatedBy = null,
                IsDeleted = false
            };

            notifications.Add(notification);
            _subscriptionRepo.addNotification(notification);

            createdCount++;
        }
        if (createdCount > 0)
        {
            await _subscriptionRepo.saveChanges();
            await publishCreated(notifications);
        }

        return createdCount;
    }

    private async Task<List<Guid>> resolveAdminNotificationRecipients(string targetType, string? targetRole)
    {
        if (targetType == "Role")
            return await _userRepo.GetActiveUserIdsByRoleAsync(targetRole!);

        return await _userRepo.GetActiveUserIdsByRolesAsync(["Family", "Caregiver", "Moderator"]);
    }

    private static string normalizeTargetType(string targetType) =>
        string.Equals(targetType?.Trim(), "Role", StringComparison.OrdinalIgnoreCase) ? "Role" : "All";

    private static string? normalizeTargetRole(string? targetRole)
    {
        if (string.IsNullOrWhiteSpace(targetRole))
            return null;

        var normalized = targetRole.Trim();
        return normalized is "Family" or "Caregiver" or "Moderator" or "Admin" ? normalized : null;
    }

    private static string buildAdminNotificationScope(string targetType, string? targetRole) =>
        targetType == "Role"
            ? $"{AdminNotificationScopePrefix}:Role:{targetRole}"
            : $"{AdminNotificationScopePrefix}:All";

    private static (string TargetType, string? TargetRole) parseAdminNotificationScope(string? relatedEntityType)
    {
        if (string.IsNullOrWhiteSpace(relatedEntityType))
            return ("All", null);

        var parts = relatedEntityType.Split(':', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
        if (parts.Length >= 2 && string.Equals(parts[1], "Role", StringComparison.OrdinalIgnoreCase))
            return ("Role", parts.Length >= 3 ? parts[2] : null);

        return ("All", null);
    }

    private static AdminNotificationGroupProjection mapAdminNotificationGroup(IEnumerable<Notification> rows)
    {
        var materialized = rows.ToList();
        var sample = materialized
            .OrderByDescending(n => n.UpdatedAt ?? n.CreatedAt)
            .First();
        var scope = parseAdminNotificationScope(sample.RelatedEntityType);

        return new AdminNotificationGroupProjection
        {
            Id = sample.RelatedEntityId!.Value,
            Title = sample.Title,
            Content = sample.Content,
            TargetType = scope.TargetType,
            TargetRole = scope.TargetRole,
            IsDeleted = materialized.All(n => n.IsDeleted),
            RecipientCount = materialized.Count,
            CreatedAt = materialized.Min(n => n.CreatedAt),
            UpdatedAt = materialized.Max(n => n.UpdatedAt),
            CreatedBy = sample.CreatedBy,
            UpdatedBy = materialized
                .OrderByDescending(n => n.UpdatedAt ?? DateTime.MinValue)
                .Select(n => n.UpdatedBy)
                .FirstOrDefault()
        };
    }

    private static NotificationResponse mapNotification(Notification notification, IReadOnlyDictionary<Guid, string> senderMap) => new()
    {
        Id = notification.Id,
        Title = notification.Title,
        Content = notification.Content,
        Type = notification.Type,
        TypeLabel = NotificationTypes.getLabel(notification.Type),
        IsRead = notification.IsRead,
        CreatedBy = notification.CreatedBy,
        SenderLabel = getSenderLabel(notification, senderMap),
        RelatedEntityId = notification.RelatedEntityId,
        RelatedEntityType = notification.RelatedEntityType,
        ActionUrl = getActionUrl(notification),
        CreatedAt = notification.CreatedAt,
        ReadAt = notification.ReadAt
    };

    private static ModeratorNotificationResponse mapModeratorNotification(Notification notification)
    {
        var recipient = notification.User;
        var recipientRole = recipient.UserRoles
            .Where(userRole => !userRole.IsDeleted && !userRole.Role.IsDeleted)
            .Select(userRole => userRole.Role.Name)
            .FirstOrDefault(role => role is "Family" or "Caregiver") ?? "User";

        return new ModeratorNotificationResponse
        {
            Id = notification.Id,
            RecipientUserId = recipient.Id,
            RecipientName = getDisplayName(recipient),
            RecipientEmail = recipient.Email,
            RecipientRole = recipientRole,
            Title = notification.Title,
            Content = notification.Content,
            IsRead = notification.IsRead,
            CreatedAt = notification.CreatedAt,
            ReadAt = notification.ReadAt
        };
    }

    private static string getSenderLabel(Notification notification, IReadOnlyDictionary<Guid, string> senderMap)
    {
        if (!notification.CreatedBy.HasValue)
            return notification.Type == NotificationTypes.AdminBroadcast ? "Admin hệ thống" : "Hệ thống";

        if (notification.CreatedBy.Value == notification.UserId)
            return string.Empty;

        return senderMap.TryGetValue(notification.CreatedBy.Value, out var senderName)
            ? senderName
            : "Người dùng";
    }

    private static string getDisplayName(User user)
    {
        var fullName = $"{user.FirstName} {user.LastName}".Trim();
        return string.IsNullOrWhiteSpace(fullName) ? user.Email : fullName;
    }

    private static string? getActionUrl(Notification notification)
    {
        return notification.Type switch
        {
            NotificationTypes.SubscriptionReminder or NotificationTypes.SubscriptionPurchased => "/subscriptions",
            NotificationTypes.CareRequestReceived or
                NotificationTypes.CareRequestApproved or
                NotificationTypes.CareRequestRejected or
                NotificationTypes.CareRequestScheduled or
                NotificationTypes.CareRequestCancelled when notification.RelatedEntityId.HasValue =>
                $"/care-requests/{notification.RelatedEntityId.Value}",
            NotificationTypes.CareRequestPending or NotificationTypes.CareReviewRequired
                when notification.RelatedEntityId.HasValue =>
                $"/moderator/care-requests/{notification.RelatedEntityId.Value}",
            NotificationTypes.CareApplicationReceived when notification.RelatedEntityId.HasValue =>
                $"/care-requests/{notification.RelatedEntityId.Value}",
            NotificationTypes.CareApplicationSubmitted or
                NotificationTypes.CareApplicationApproved or
                NotificationTypes.CareApplicationRejected when notification.RelatedEntityId.HasValue =>
                $"/care-applications/{notification.RelatedEntityId.Value}",
            NotificationTypes.CaregiverProfileFavorited => "/profile",
            NotificationTypes.FamilyContactRequestReceived or
                NotificationTypes.FamilyContactRequestAccepted or
                NotificationTypes.FamilyContactRequestRejected => "/contact-requests",
            NotificationTypes.BookingConfirmationRequested or
            NotificationTypes.BookingConfirmed or
            NotificationTypes.BookingDeclined when notification.RelatedEntityId.HasValue =>
                $"/bookings/{notification.RelatedEntityId.Value}",
            NotificationTypes.CareAgreementSignatureRequested or
            NotificationTypes.CareAgreementFullySigned when notification.RelatedEntityId.HasValue =>
                $"/contracts/{notification.RelatedEntityId.Value}",
            NotificationTypes.ShiftOffer or
                NotificationTypes.ShiftAccepted or
                NotificationTypes.ShiftDeclined or
                NotificationTypes.ShiftCompleted or
                NotificationTypes.ShiftConfirmed or
                NotificationTypes.ShiftCancelled when notification.RelatedEntityId.HasValue =>
                $"/shifts/{notification.RelatedEntityId.Value}",
            NotificationTypes.BookingExpired when notification.RelatedEntityId.HasValue =>
                $"/bookings/{notification.RelatedEntityId.Value}",
            NotificationTypes.ContractCreated when notification.RelatedEntityId.HasValue =>
                $"/contracts/{notification.RelatedEntityId.Value}",
            NotificationTypes.MessageToModerator when notification.RelatedEntityId.HasValue =>
                $"/messages?conversationId={notification.RelatedEntityId.Value}",
            NotificationTypes.ReportSubmitted when notification.RelatedEntityId.HasValue =>
                $"/moderator/reports/{notification.RelatedEntityId.Value}",
            NotificationTypes.ReportSubmitted => "/moderator/reports",
            NotificationTypes.VerificationRequestSubmitted when notification.RelatedEntityId.HasValue =>
                $"/moderator/verification-requests/{notification.RelatedEntityId.Value}",
            NotificationTypes.VerificationRequestApproved or
                NotificationTypes.VerificationRequestRejected or
                NotificationTypes.VerificationRequestCreated when notification.RelatedEntityId.HasValue =>
                $"/verification-requests/{notification.RelatedEntityId.Value}",
            NotificationTypes.CareTaskReminder or
            NotificationTypes.CareTaskCompleted or
            NotificationTypes.CareTaskMissed when notification.RelatedEntityId.HasValue =>
                $"/care-tasks/occurrences/{notification.RelatedEntityId.Value}",
            _ => null
        };
    }

    private Task publishCreated(Notification notification) =>
        publishToUser(notification.UserId, "NotificationReceived", notification.Id);

    private Task publishCreated(IEnumerable<Notification> notifications) =>
        Task.WhenAll(notifications.Select(publishCreated));

    private Task publishUpdated(IEnumerable<Notification> notifications) =>
        Task.WhenAll(notifications
            .GroupBy(notification => notification.UserId)
            .Select(group => publishToUser(group.Key, "NotificationUpdated")));

    private async Task publishToUser(Guid userId, string eventName, Guid? notificationId = null)
    {
        try
        {
            await _notificationHub.Clients.Group(userId.ToString()).SendAsync(eventName, new
            {
                notificationId,
                occurredAt = DateTime.UtcNow
            });
        }
        catch (Exception exception)
        {
            // Notification persistence remains authoritative; polling will recover missed events.
            _logger.LogWarning(exception, "Could not publish {EventName} to user {UserId}.", eventName, userId);
        }
    }

    private sealed class AdminNotificationGroupProjection
    {
        public Guid Id { get; set; }
        public string Title { get; set; } = "";
        public string Content { get; set; } = "";
        public string TargetType { get; set; } = "All";
        public string? TargetRole { get; set; }
        public bool IsDeleted { get; set; }
        public int RecipientCount { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? UpdatedAt { get; set; }
        public Guid? CreatedBy { get; set; }
        public Guid? UpdatedBy { get; set; }
    }
}

