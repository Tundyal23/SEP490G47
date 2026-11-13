using CareNest_API.Data;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class AuditLogRepository(CareNestDbContext db) : IAuditLogRepository
{
    private static readonly string[] SupportedEntityTypes =
    [
        "CareRequest", "VerificationRequest", "Report", "Blog", "FAQ", "BlogCategory", "Notification", "User"
    ];

    public void Add(AuditLog auditLog) => db.AuditLogs.Add(auditLog);

    public async Task<(List<AuditLog> Items, int TotalCount)> GetModeratorHistoryAsync(
        string? entityType,
        string? action,
        Guid? moderatorUserId,
        DateTime? fromDateUtc,
        DateTime? toDateUtc,
        string? search,
        int page,
        int pageSize)
    {
        var query = db.AuditLogs
            .AsNoTracking()
            .Include(log => log.User)
            .Where(log => !log.IsDeleted &&
                (log.Action.StartsWith(ModerationAuditActions.Prefix) ||
                 log.Action.StartsWith(ManagerAuditActions.Prefix)) &&
                log.EntityType != null && SupportedEntityTypes.Contains(log.EntityType));

        if (!string.IsNullOrWhiteSpace(entityType))
            query = query.Where(log => log.EntityType == entityType.Trim());
        if (!string.IsNullOrWhiteSpace(action))
            query = query.Where(log => log.Action == action.Trim());
        if (moderatorUserId.HasValue)
            query = query.Where(log => log.UserId == moderatorUserId.Value);
        if (fromDateUtc.HasValue)
            query = query.Where(log => log.CreatedAt >= fromDateUtc.Value);
        if (toDateUtc.HasValue)
            query = query.Where(log => log.CreatedAt <= toDateUtc.Value);
        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim().ToLower();
            query = query.Where(log =>
                log.Action.ToLower().Contains(term) ||
                (log.EntityType != null && log.EntityType.ToLower().Contains(term)) ||
                (log.NewValue != null && log.NewValue.ToLower().Contains(term)) ||
                (log.User != null && (
                    log.User.Email.ToLower().Contains(term) ||
                    log.User.FirstName.ToLower().Contains(term) ||
                    log.User.LastName.ToLower().Contains(term))));
        }

        var totalCount = await query.CountAsync();
        var items = await query
            .OrderByDescending(log => log.CreatedAt)
            .ThenByDescending(log => log.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        return (items, totalCount);
    }

    public Task<AuditLog?> GetModeratorHistoryByIdAsync(Guid id) =>
        db.AuditLogs
            .AsNoTracking()
            .Include(log => log.User)
            .FirstOrDefaultAsync(log => !log.IsDeleted && log.Id == id &&
                (log.Action.StartsWith(ModerationAuditActions.Prefix) ||
                 log.Action.StartsWith(ManagerAuditActions.Prefix)) &&
                log.EntityType != null && SupportedEntityTypes.Contains(log.EntityType));

    public async Task<(List<AuditLog> Items, int TotalCount)> GetManagerAccountStatusHistoryAsync(
        Guid targetUserId,
        int page,
        int pageSize)
    {
        var query = db.AuditLogs
            .AsNoTracking()
            .Include(log => log.User)
            .Where(log => !log.IsDeleted &&
                log.Action == AccountAuditActions.ManagerAccountStatusChanged &&
                log.EntityType == "User" &&
                log.EntityId == targetUserId);

        var totalCount = await query.CountAsync();
        var items = await query
            .OrderByDescending(log => log.CreatedAt)
            .ThenByDescending(log => log.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        return (items, totalCount);
    }

    public async Task<(List<AuditLog> Items, int TotalCount)> GetAdminAuditLogsAsync(
        string? roleGroup,
        string? action,
        string? entityType,
        Guid? actorUserId,
        Guid? entityId,
        DateTime? fromDateUtc,
        DateTime? toDateUtc,
        string? search,
        int page,
        int pageSize)
    {
        var query = db.AuditLogs
            .AsNoTracking()
            .Include(log => log.User)
            .Where(log => !log.IsDeleted);

        query = ApplyRoleGroup(query, roleGroup);
        if (!string.IsNullOrWhiteSpace(action))
            query = query.Where(log => log.Action == action.Trim());
        if (!string.IsNullOrWhiteSpace(entityType))
            query = query.Where(log => log.EntityType == entityType.Trim());
        if (actorUserId.HasValue)
            query = query.Where(log => log.UserId == actorUserId.Value);
        if (entityId.HasValue)
            query = query.Where(log => log.EntityId == entityId.Value);
        if (fromDateUtc.HasValue)
            query = query.Where(log => log.CreatedAt >= fromDateUtc.Value);
        if (toDateUtc.HasValue)
            query = query.Where(log => log.CreatedAt <= toDateUtc.Value);
        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim().ToLower();
            query = query.Where(log =>
                log.Action.ToLower().Contains(term) ||
                (log.EntityType != null && log.EntityType.ToLower().Contains(term)) ||
                (log.User != null && (
                    log.User.Email.ToLower().Contains(term) ||
                    log.User.FirstName.ToLower().Contains(term) ||
                    log.User.LastName.ToLower().Contains(term))));
        }

        var totalCount = await query.CountAsync();
        var items = await query
            .OrderByDescending(log => log.CreatedAt)
            .ThenByDescending(log => log.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        return (items, totalCount);
    }

    public Task<AuditLog?> GetAdminAuditLogByIdAsync(Guid id) =>
        db.AuditLogs
            .AsNoTracking()
            .Include(log => log.User)
            .FirstOrDefaultAsync(log => !log.IsDeleted && log.Id == id);

    public async Task<(List<string> Actions, List<string> EntityTypes)> GetAdminAuditLogFilterOptionsAsync()
    {
        var actions = await db.AuditLogs
            .AsNoTracking()
            .Where(log => !log.IsDeleted)
            .Select(log => log.Action)
            .Distinct()
            .OrderBy(action => action)
            .ToListAsync();
        var entityTypes = await db.AuditLogs
            .AsNoTracking()
            .Where(log => !log.IsDeleted && log.EntityType != null)
            .Select(log => log.EntityType!)
            .Distinct()
            .OrderBy(entityType => entityType)
            .ToListAsync();

        return (actions, entityTypes);
    }

    private static IQueryable<AuditLog> ApplyRoleGroup(IQueryable<AuditLog> query, string? roleGroup) =>
        roleGroup switch
        {
            AuditLogCatalog.AdminRoleGroup => query.Where(log => log.Action.StartsWith("Admin.")),
            AuditLogCatalog.ManagerRoleGroup => query.Where(log => log.Action.StartsWith("Manager.")),
            AuditLogCatalog.ModeratorRoleGroup => query.Where(log => log.Action.StartsWith("Moderator.")),
            AuditLogCatalog.CustomerSupportRoleGroup => query.Where(log => log.Action.StartsWith("CustomerSupport.")),
            AuditLogCatalog.OtherRoleGroup => query.Where(log =>
                !log.Action.StartsWith("Admin.") &&
                !log.Action.StartsWith("Manager.") &&
                !log.Action.StartsWith("Moderator.") &&
                !log.Action.StartsWith("CustomerSupport.")),
            _ => query
        };
}
