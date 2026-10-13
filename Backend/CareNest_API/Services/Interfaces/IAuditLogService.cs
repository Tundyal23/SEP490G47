namespace CareNest_API.Services.Interfaces;

public interface IAuditLogService
{
    void Record(Guid actorUserId, string action, string entityType, Guid entityId, object? oldValue = null, object? newValue = null);
}
