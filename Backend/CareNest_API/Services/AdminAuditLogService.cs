using System.Text.Json;
using System.Text.Json.Nodes;
using CareNest_API.DTOs.Admin;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class AdminAuditLogService(IAuditLogRepository auditLogRepository) : IAdminAuditLogService
{
    private static readonly HashSet<string> SensitivePropertyNames = new(StringComparer.OrdinalIgnoreCase)
    {
        "password", "passwordhash", "currentpassword", "newpassword", "token", "accesstoken",
        "refreshtoken", "otp", "otpcode", "smtppassword", "connectionstring", "apikey",
        "checksumkey", "secret", "clientsecret"
    };

    public async Task<AdminAuditLogListResponse> GetListAsync(AdminAuditLogQuery query)
    {
        var (page, pageSize, roleGroup) = NormalizeAndValidate(query);
        var (items, totalCount) = await auditLogRepository.GetAdminAuditLogsAsync(
            roleGroup,
            query.Action,
            query.EntityType,
            query.ActorUserId,
            query.EntityId,
            query.FromDateUtc,
            query.ToDateUtc,
            query.Search,
            page,
            pageSize);

        return new AdminAuditLogListResponse
        {
            Items = items.Select(MapListItem).ToList(),
            TotalCount = totalCount,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<AdminAuditLogDetailResponse> GetDetailAsync(Guid id)
    {
        var auditLog = await auditLogRepository.GetAdminAuditLogByIdAsync(id)
            ?? throw new KeyNotFoundException("Không tìm thấy audit log.");
        var item = MapListItem(auditLog);

        return new AdminAuditLogDetailResponse
        {
            Id = item.Id,
            CreatedAt = item.CreatedAt,
            ActorUserId = item.ActorUserId,
            ActorName = item.ActorName,
            ActorEmail = item.ActorEmail,
            RoleGroup = item.RoleGroup,
            Action = item.Action,
            ActionLabel = item.ActionLabel,
            EntityType = item.EntityType,
            EntityId = item.EntityId,
            Summary = item.Summary,
            OldValue = MapPayload(auditLog.OldValue),
            NewValue = MapPayload(auditLog.NewValue)
        };
    }

    public async Task<AdminAuditLogFilterOptionsResponse> GetFilterOptionsAsync()
    {
        var (actions, entityTypes) = await auditLogRepository.GetAdminAuditLogFilterOptionsAsync();
        return new AdminAuditLogFilterOptionsResponse
        {
            RoleGroups = AuditLogCatalog.RoleGroups,
            Actions = actions,
            EntityTypes = entityTypes
        };
    }

    private static (int Page, int PageSize, string? RoleGroup) NormalizeAndValidate(AdminAuditLogQuery query)
    {
        if (query.FromDateUtc.HasValue && query.ToDateUtc.HasValue && query.FromDateUtc > query.ToDateUtc)
            throw new InvalidOperationException("Khoảng thời gian lọc không hợp lệ.");
        if (query.Search?.Length > 100)
            throw new InvalidOperationException("Từ khóa tìm kiếm không được vượt quá 100 ký tự.");
        if (query.Action?.Length > 100)
            throw new InvalidOperationException("Action không được vượt quá 100 ký tự.");
        if (query.EntityType?.Length > 50)
            throw new InvalidOperationException("Entity type không được vượt quá 50 ký tự.");

        string? roleGroup = null;
        if (!string.IsNullOrWhiteSpace(query.RoleGroup))
        {
            roleGroup = AuditLogCatalog.RoleGroups.FirstOrDefault(group =>
                string.Equals(group, query.RoleGroup.Trim(), StringComparison.OrdinalIgnoreCase));
            if (roleGroup == null)
                throw new InvalidOperationException("Nhóm role audit log không hợp lệ.");
        }

        return (Math.Max(1, query.Page), Math.Clamp(query.PageSize, 1, 100), roleGroup);
    }

    private static AdminAuditLogListItemResponse MapListItem(AuditLog auditLog)
    {
        var actorName = $"{auditLog.User?.FirstName} {auditLog.User?.LastName}".Trim();
        actorName = string.IsNullOrWhiteSpace(actorName) ? auditLog.User?.Email ?? "Không xác định" : actorName;
        var actionLabel = AuditLogCatalog.GetActionLabel(auditLog.Action);
        var entityType = auditLog.EntityType ?? "Unknown";
        var entityReference = auditLog.EntityId?.ToString() ?? "N/A";

        return new AdminAuditLogListItemResponse
        {
            Id = auditLog.Id,
            CreatedAt = auditLog.CreatedAt,
            ActorUserId = auditLog.UserId,
            ActorName = actorName,
            ActorEmail = auditLog.User?.Email ?? string.Empty,
            RoleGroup = AuditLogCatalog.GetRoleGroup(auditLog.Action),
            Action = auditLog.Action,
            ActionLabel = actionLabel,
            EntityType = entityType,
            EntityId = auditLog.EntityId,
            Summary = $"{actionLabel} ({entityType}: {entityReference})"
        };
    }

    private static AdminAuditLogPayloadResponse? MapPayload(string? payload)
    {
        if (string.IsNullOrWhiteSpace(payload))
            return null;

        try
        {
            var node = JsonNode.Parse(payload);
            if (node == null)
                return new AdminAuditLogPayloadResponse { IsUnavailable = true };

            RedactSensitiveValues(node);
            using var document = JsonDocument.Parse(node.ToJsonString());
            return new AdminAuditLogPayloadResponse { Value = document.RootElement.Clone() };
        }
        catch (JsonException)
        {
            return new AdminAuditLogPayloadResponse { IsUnavailable = true };
        }
    }

    private static void RedactSensitiveValues(JsonNode node)
    {
        if (node is JsonObject jsonObject)
        {
            foreach (var property in jsonObject.ToList())
            {
                if (SensitivePropertyNames.Contains(property.Key))
                {
                    jsonObject[property.Key] = "[REDACTED]";
                    continue;
                }

                if (property.Value != null)
                    RedactSensitiveValues(property.Value);
            }
            return;
        }

        if (node is JsonArray jsonArray)
        {
            foreach (var item in jsonArray)
            {
                if (item != null)
                    RedactSensitiveValues(item);
            }
        }
    }
}
