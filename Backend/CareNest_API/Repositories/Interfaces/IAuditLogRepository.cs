using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IAuditLogRepository
{
    void Add(AuditLog auditLog);
    Task<(List<AuditLog> Items, int TotalCount)> GetModeratorHistoryAsync(
        string? entityType,
        string? action,
        Guid? moderatorUserId,
        DateTime? fromDateUtc,
        DateTime? toDateUtc,
        string? search,
        int page,
        int pageSize);
    Task<AuditLog?> GetModeratorHistoryByIdAsync(Guid id);
    Task<(List<AuditLog> Items, int TotalCount)> GetManagerAccountStatusHistoryAsync(
        Guid targetUserId,
        int page,
        int pageSize);
    Task<(List<AuditLog> Items, int TotalCount)> GetAdminAuditLogsAsync(
        string? roleGroup,
        string? action,
        string? entityType,
        Guid? actorUserId,
        Guid? entityId,
        DateTime? fromDateUtc,
        DateTime? toDateUtc,
        string? search,
        int page,
        int pageSize);
    Task<AuditLog?> GetAdminAuditLogByIdAsync(Guid id);
    Task<(List<string> Actions, List<string> EntityTypes)> GetAdminAuditLogFilterOptionsAsync();
}
