using CareNest_API.Data;
using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class CustomerSupportHistoryRepository(CareNestDbContext db) : ICustomerSupportHistoryRepository
{
    public Task<User?> GetCustomerWithRolesAsync(Guid customerUserId) =>
        db.Users.AsNoTracking()
            .Include(user => user.UserRoles.Where(userRole => !userRole.IsDeleted))
                .ThenInclude(userRole => userRole.Role)
            .FirstOrDefaultAsync(user => user.Id == customerUserId && !user.IsDeleted);

    public async Task<(int Total, int Received, int InProgress, int Resolved, int Closed)> GetSummaryAsync(
        Guid customerUserId,
        CustomerSupportHistoryQuery query)
    {
        var requests = BuildRequestQuery(customerUserId, query, applyStatus: false);
        return (
            await requests.CountAsync(),
            await requests.CountAsync(request => request.Status == (int)CustomerSupportRequestStatus.Received),
            await requests.CountAsync(request => request.Status == (int)CustomerSupportRequestStatus.InProgress),
            await requests.CountAsync(request => request.Status == (int)CustomerSupportRequestStatus.Resolved),
            await requests.CountAsync(request => request.Status == (int)CustomerSupportRequestStatus.Closed));
    }

    public async Task<(List<CustomerSupportRequest> Items, int Total)> GetPagedRequestsAsync(
        Guid customerUserId,
        CustomerSupportHistoryQuery query)
    {
        var requests = BuildRequestQuery(customerUserId, query, applyStatus: true);
        var total = await requests.CountAsync();
        var items = await requests
            .Include(request => request.AssignedSupportUser)
            .Include(request => request.CustomerSupportRequestNotes.Where(note => !note.IsDeleted))
                .ThenInclude(note => note.AuthorUser)
            .OrderByDescending(request => request.CreatedAt)
            .ThenByDescending(request => request.Id)
            .Skip((query.Page - 1) * query.PageSize)
            .Take(query.PageSize)
            .AsSplitQuery()
            .ToListAsync();

        return (items, total);
    }

    public Task<List<AuditLog>> GetAccountStatusHistoryAsync(
        Guid customerUserId,
        CustomerSupportHistoryQuery query)
    {
        var logs = db.AuditLogs.AsNoTracking()
            .Include(log => log.User)
            .Where(log => !log.IsDeleted &&
                          log.Action == AccountAuditActions.ManagerAccountStatusChanged &&
                          log.EntityType == "User" &&
                          log.EntityId == customerUserId);
        logs = ApplyDateRange(logs, query);

        return logs
            .OrderByDescending(log => log.CreatedAt)
            .ThenByDescending(log => log.Id)
            .Take(100)
            .ToListAsync();
    }

    public Task<List<AuditLog>> GetSupportRequestAuditLogsAsync(
        IReadOnlyCollection<Guid> requestIds,
        CustomerSupportHistoryQuery query)
    {
        if (requestIds.Count == 0)
            return Task.FromResult(new List<AuditLog>());

        var ids = requestIds.ToList();
        var logs = db.AuditLogs.AsNoTracking()
            .Include(log => log.User)
            .Where(log => !log.IsDeleted &&
                          log.EntityType == "CustomerSupportRequest" &&
                          log.EntityId.HasValue && ids.Contains(log.EntityId.Value) &&
                          (log.Action == CustomerSupportAuditActions.Assigned ||
                           log.Action == CustomerSupportAuditActions.StatusChanged));
        logs = ApplyDateRange(logs, query);

        return logs
            .OrderByDescending(log => log.CreatedAt)
            .ThenByDescending(log => log.Id)
            .Take(200)
            .ToListAsync();
    }

    public Task<List<AuditLog>> GetLoginAssistanceAuditLogsAsync(
        Guid customerUserId,
        CustomerSupportHistoryQuery query)
    {
        var logs = db.AuditLogs.AsNoTracking()
            .Include(log => log.User)
            .Where(log => !log.IsDeleted &&
                          log.EntityType == "User" &&
                          log.EntityId == customerUserId &&
                          (log.Action == CustomerSupportLoginAssistanceAuditActions.LoginAssistanceViewed ||
                           log.Action == CustomerSupportLoginAssistanceAuditActions.VerificationOtpResent ||
                           log.Action == CustomerSupportLoginAssistanceAuditActions.PasswordResetOtpSent));
        logs = ApplyDateRange(logs, query);

        return logs
            .OrderByDescending(log => log.CreatedAt)
            .ThenByDescending(log => log.Id)
            .Take(200)
            .ToListAsync();
    }

    public Task<List<AuditLog>> GetDirectNotificationAuditLogsAsync(
        Guid customerUserId,
        CustomerSupportHistoryQuery query)
    {
        var logs = db.AuditLogs.AsNoTracking()
            .Include(log => log.User)
            .Where(log => !log.IsDeleted &&
                          log.EntityType == "User" &&
                          log.EntityId == customerUserId &&
                          log.Action == CustomerSupportNotificationAuditActions.DirectNotificationSent);
        logs = ApplyDateRange(logs, query);

        return logs
            .OrderByDescending(log => log.CreatedAt)
            .ThenByDescending(log => log.Id)
            .Take(200)
            .ToListAsync();
    }

    private IQueryable<CustomerSupportRequest> BuildRequestQuery(
        Guid customerUserId,
        CustomerSupportHistoryQuery query,
        bool applyStatus)
    {
        var requests = db.CustomerSupportRequests.AsNoTracking()
            .Where(request => !request.IsDeleted && request.RequesterUserId == customerUserId);

        if (applyStatus && query.StatusValue.HasValue)
            requests = requests.Where(request => request.Status == query.StatusValue.Value);
        if (query.FromDate.HasValue)
        {
            var fromUtc = query.FromDate.Value.ToDateTime(TimeOnly.MinValue, DateTimeKind.Utc);
            requests = requests.Where(request => request.CreatedAt >= fromUtc);
        }
        if (query.ToDate.HasValue)
        {
            var toExclusiveUtc = query.ToDate.Value.AddDays(1).ToDateTime(TimeOnly.MinValue, DateTimeKind.Utc);
            requests = requests.Where(request => request.CreatedAt < toExclusiveUtc);
        }

        return requests;
    }

    private static IQueryable<AuditLog> ApplyDateRange(
        IQueryable<AuditLog> logs,
        CustomerSupportHistoryQuery query)
    {
        if (query.FromDate.HasValue)
        {
            var fromUtc = query.FromDate.Value.ToDateTime(TimeOnly.MinValue, DateTimeKind.Utc);
            logs = logs.Where(log => log.CreatedAt >= fromUtc);
        }
        if (query.ToDate.HasValue)
        {
            var toExclusiveUtc = query.ToDate.Value.AddDays(1).ToDateTime(TimeOnly.MinValue, DateTimeKind.Utc);
            logs = logs.Where(log => log.CreatedAt < toExclusiveUtc);
        }

        return logs;
    }
}
