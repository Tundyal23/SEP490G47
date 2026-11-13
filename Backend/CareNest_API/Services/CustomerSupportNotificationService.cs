using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CustomerSupportNotificationService(
    ICustomerSupportNotificationRepository repository,
    IAuditLogService auditLogService) : ICustomerSupportNotificationService
{
    public async Task<CustomerSupportNotificationResponse> SendAsync(
        Guid supportUserId,
        SendCustomerSupportNotificationRequest request)
    {
        var title = request.Title?.Trim() ?? string.Empty;
        var content = request.Content?.Trim() ?? string.Empty;
        if (request.RecipientUserId == Guid.Empty)
            throw new InvalidOperationException("Người nhận thông báo là bắt buộc.");
        if (request.RecipientUserId == supportUserId)
            throw new InvalidOperationException("Customer Support không thể gửi thông báo cho chính mình.");
        if (string.IsNullOrWhiteSpace(title) || string.IsNullOrWhiteSpace(content))
            throw new InvalidOperationException("Tiêu đề và nội dung thông báo là bắt buộc.");
        if (title.Length > 200 || content.Length > 1000)
            throw new InvalidOperationException("Tiêu đề tối đa 200 ký tự và nội dung tối đa 1000 ký tự.");

        var recipient = await repository.GetCustomerWithRolesAsync(request.RecipientUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy người nhận thông báo.");
        var recipientRole = GetCustomerRoleOrThrow(recipient);
        if (recipient.Status != (int)UserStatus.Active)
            throw new InvalidOperationException("Chỉ có thể gửi thông báo cho tài khoản đang hoạt động.");

        if (request.CustomerSupportRequestId.HasValue &&
            !await repository.CustomerSupportRequestBelongsToCustomerAsync(
                request.CustomerSupportRequestId.Value,
                recipient.Id))
        {
            throw new InvalidOperationException("Yêu cầu hỗ trợ không thuộc về khách hàng này hoặc không tồn tại.");
        }

        var notification = new Notification
        {
            Id = Guid.NewGuid(),
            UserId = recipient.Id,
            Title = title,
            Content = content,
            Type = NotificationTypes.CustomerSupportDirectNotification,
            IsRead = false,
            RelatedEntityId = request.CustomerSupportRequestId,
            RelatedEntityType = request.CustomerSupportRequestId.HasValue ? "CustomerSupportRequest" : null,
            CreatedAt = DateTime.UtcNow,
            CreatedBy = supportUserId,
            IsDeleted = false
        };

        repository.AddNotification(notification);
        auditLogService.Record(
            supportUserId,
            CustomerSupportNotificationAuditActions.DirectNotificationSent,
            "User",
            recipient.Id,
            newValue: new
            {
                notificationId = notification.Id,
                recipientName = GetDisplayName(recipient),
                recipientEmail = recipient.Email,
                recipientRole,
                title,
                customerSupportRequestId = request.CustomerSupportRequestId
            });
        await repository.SaveChangesAsync();

        notification.User = recipient;
        return Map(notification, recipientRole);
    }

    public async Task<CustomerSupportNotificationListResponse> GetSentAsync(Guid supportUserId, int page, int pageSize)
    {
        page = Math.Max(page, 1);
        pageSize = Math.Clamp(pageSize, 1, 100);

        var result = await repository.GetSentNotificationsAsync(supportUserId, page, pageSize);
        return new CustomerSupportNotificationListResponse
        {
            Items = result.Items.Select(Map).ToList(),
            Page = page,
            PageSize = pageSize,
            TotalCount = result.TotalCount,
            TotalPages = result.TotalCount == 0 ? 1 : (int)Math.Ceiling(result.TotalCount / (double)pageSize)
        };
    }

    public async Task<CustomerSupportNotificationResponse?> GetSentDetailAsync(Guid supportUserId, Guid notificationId)
    {
        var notification = await repository.GetSentNotificationAsync(supportUserId, notificationId);
        return notification == null ? null : Map(notification);
    }

    private static CustomerSupportNotificationResponse Map(Notification notification) =>
        Map(notification, GetCustomerRole(notification.User) ?? string.Empty);

    private static CustomerSupportNotificationResponse Map(Notification notification, string recipientRole) => new()
    {
        Id = notification.Id,
        RecipientUserId = notification.UserId,
        RecipientName = GetDisplayName(notification.User),
        RecipientEmail = notification.User.Email,
        RecipientRole = recipientRole,
        Title = notification.Title,
        Content = notification.Content,
        CustomerSupportRequestId = notification.RelatedEntityType == "CustomerSupportRequest"
            ? notification.RelatedEntityId
            : null,
        IsRead = notification.IsRead,
        CreatedAt = notification.CreatedAt,
        ReadAt = notification.ReadAt
    };

    private static string GetCustomerRoleOrThrow(User user)
    {
        var role = GetCustomerRole(user);
        var hasInternalRole = user.UserRoles.Any(userRole =>
            !userRole.IsDeleted && !userRole.Role.IsDeleted &&
            userRole.Role.Name is "Admin" or "Manager" or "Moderator" or "CustomerSupport" or "Customer Support");

        if (role == null || hasInternalRole)
            throw new InvalidOperationException("Customer Support chỉ có thể gửi thông báo riêng cho Family hoặc Caregiver.");

        return role;
    }

    private static string? GetCustomerRole(User user) => user.UserRoles
        .Where(userRole => !userRole.IsDeleted && !userRole.Role.IsDeleted)
        .Select(userRole => userRole.Role.Name)
        .FirstOrDefault(role => role is "Family" or "Caregiver");

    private static string GetDisplayName(User user)
    {
        var displayName = $"{user.FirstName} {user.LastName}".Trim();
        return string.IsNullOrWhiteSpace(displayName) ? user.Email : displayName;
    }
}
