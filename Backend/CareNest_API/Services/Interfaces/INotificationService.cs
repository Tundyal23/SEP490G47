using CareNest_API.DTOs.Notification;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace CareNest_API.Services.Interfaces;
    public interface INotificationService
    {
    Task<NotificationListResponse> getMyNotifications(Guid userId, int page, int pageSize);
    Task<int> getUnreadCount(Guid userId);
    Task<NotificationResponse> markAsRead(Guid userId, Guid notificationId);
    Task<int> markAllAsRead(Guid userId);
    Task<int> createSubscriptionExpiryReminders();
    Task createNotification(
        Guid userId,
        string title,
        string content,
        int type,
        Guid? relatedEntityId = null,
        string? relatedEntityType = null,
        Guid? createdBy = null);

    Task<Guid> SaveNotificationAsync(
        Guid userId,
        string title,
        string content,
        int type,
        Guid? relatedEntityId = null,
        string? relatedEntityType = null,
        Guid? createdBy = null);
    Task PublishPersistedNotificationAsync(Guid userId, Guid notificationId);

    Task createNotificationForUsers(
        IEnumerable<Guid> userIds,
        string title,
        string content,
        int type,
        Guid? relatedEntityId = null,
        string? relatedEntityType = null,
        Guid? createdBy = null);

    Task createNotificationForModerators(
       string title,
       string content,
       int type,
       Guid? relatedEntityId = null,
       string? relatedEntityType = null,
       Guid? createdBy = null);

    Task<ModeratorNotificationListResponse> getModeratorDirectNotifications(
        Guid moderatorUserId,
        int page,
        int pageSize);
    Task<ModeratorNotificationResponse?> getModeratorDirectNotificationDetail(
        Guid moderatorUserId,
        Guid notificationId);
    Task<ModeratorNotificationResponse> createModeratorDirectNotification(
        Guid moderatorUserId,
        SendModeratorNotificationRequest request);

    Task<AdminNotificationListResponse> getAdminNotifications(string? search, bool? isDeleted, int page, int pageSize);
    Task<AdminNotificationDetailResponse?> getAdminNotificationDetail(Guid broadcastId);
    Task<AdminNotificationDetailResponse> createAdminNotification(Guid adminUserId, AdminNotificationUpsertRequest request);
    Task<AdminNotificationDetailResponse> updateAdminNotification(
       Guid broadcastId,
       Guid adminUserId,
       AdminNotificationUpsertRequest request);
    Task toggleAdminNotificationStatus(Guid broadcastId, Guid adminUserId, bool isDeleted);

}

