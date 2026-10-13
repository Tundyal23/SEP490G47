using CareNest_API.Data;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class CustomerSupportNotificationRepository(CareNestDbContext db)
    : ICustomerSupportNotificationRepository
{
    public Task<User?> GetCustomerWithRolesAsync(Guid customerUserId) =>
        db.Users.AsNoTracking()
            .Include(user => user.UserRoles)
                .ThenInclude(userRole => userRole.Role)
            .FirstOrDefaultAsync(user => user.Id == customerUserId && !user.IsDeleted);

    public Task<bool> CustomerSupportRequestBelongsToCustomerAsync(Guid requestId, Guid customerUserId) =>
        db.CustomerSupportRequests.AsNoTracking()
            .AnyAsync(request => request.Id == requestId &&
                                 request.RequesterUserId == customerUserId &&
                                 !request.IsDeleted);

    public void AddNotification(Notification notification) => db.Notifications.Add(notification);

    public Task SaveChangesAsync() => db.SaveChangesAsync();

    public async Task<(IReadOnlyList<Notification> Items, int TotalCount)> GetSentNotificationsAsync(
        Guid supportUserId,
        int page,
        int pageSize)
    {
        var query = BuildSentNotificationsQuery(supportUserId);
        var totalCount = await query.CountAsync();
        var items = await query
            .OrderByDescending(notification => notification.CreatedAt)
            .ThenByDescending(notification => notification.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        return (items, totalCount);
    }

    public Task<Notification?> GetSentNotificationAsync(Guid supportUserId, Guid notificationId) =>
        BuildSentNotificationsQuery(supportUserId)
            .FirstOrDefaultAsync(notification => notification.Id == notificationId);

    private IQueryable<Notification> BuildSentNotificationsQuery(Guid supportUserId) =>
        db.Notifications.AsNoTracking()
            .Include(notification => notification.User)
                .ThenInclude(user => user.UserRoles)
                    .ThenInclude(userRole => userRole.Role)
            .Where(notification => !notification.IsDeleted &&
                                   notification.CreatedBy == supportUserId &&
                                   notification.Type == NotificationTypes.CustomerSupportDirectNotification);
}
