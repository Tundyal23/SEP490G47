using System.Text.Json;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class AuditLogService(IAuditLogRepository auditLogRepository) : IAuditLogService
{
    private static readonly JsonSerializerOptions SerializerOptions = new(JsonSerializerDefaults.Web);

    public void Record(Guid actorUserId, string action, string entityType, Guid entityId, object? oldValue = null, object? newValue = null)
    {
        auditLogRepository.Add(new AuditLog
        {
            Id = Guid.NewGuid(),
            UserId = actorUserId,
            Action = action,
            EntityType = entityType,
            EntityId = entityId,
            OldValue = oldValue == null ? null : JsonSerializer.Serialize(oldValue, SerializerOptions),
            NewValue = newValue == null ? null : JsonSerializer.Serialize(newValue, SerializerOptions),
            CreatedAt = DateTime.UtcNow,
            IsDeleted = false
        });
    }
}
