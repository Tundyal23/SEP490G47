using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface ICustomerSupportNotificationRepository
{
    Task<User?> GetCustomerWithRolesAsync(Guid customerUserId);
    Task<bool> CustomerSupportRequestBelongsToCustomerAsync(Guid requestId, Guid customerUserId);
    void AddNotification(Notification notification);
    Task SaveChangesAsync();
    Task<(IReadOnlyList<Notification> Items, int TotalCount)> GetSentNotificationsAsync(
        Guid supportUserId,
        int page,
        int pageSize);
    Task<Notification?> GetSentNotificationAsync(Guid supportUserId, Guid notificationId);
}
