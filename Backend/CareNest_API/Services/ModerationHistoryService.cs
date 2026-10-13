using System.Text.Json;
using CareNest_API.DTOs.Moderation;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class ModerationHistoryService(IAuditLogRepository auditLogRepository) : IModerationHistoryService
{
    private static readonly HashSet<string> EntityTypes =
    ["CareRequest", "VerificationRequest", "Report", "Blog", "FAQ", "BlogCategory", "Notification", "User"];

    public async Task<ModerationHistoryListResponse> GetListAsync(ModerationHistoryQuery query)
    {
        var page = Math.Max(1, query.Page);
        var pageSize = Math.Clamp(query.PageSize, 1, 100);
        ValidateFilters(query);

        var (items, totalCount) = await auditLogRepository.GetModeratorHistoryAsync(
            query.EntityType, query.Action, query.ModeratorUserId,
            query.FromDateUtc, query.ToDateUtc, query.Search, page, pageSize);

        return new ModerationHistoryListResponse
        {
            Items = items.Select(MapListItem).ToList(),
            TotalCount = totalCount,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<ModerationHistoryDetailResponse> GetDetailAsync(Guid id)
    {
        var auditLog = await auditLogRepository.GetModeratorHistoryByIdAsync(id)
            ?? throw new KeyNotFoundException("Không tìm thấy lịch sử kiểm duyệt.");

        var item = MapListItem(auditLog);
        return new ModerationHistoryDetailResponse
        {
            Id = item.Id,
            CreatedAt = item.CreatedAt,
            ModeratorUserId = item.ModeratorUserId,
            ModeratorName = item.ModeratorName,
            ModeratorEmail = item.ModeratorEmail,
            Action = item.Action,
            ActionLabel = item.ActionLabel,
            EntityType = item.EntityType,
            EntityId = item.EntityId,
            EntityLabel = item.EntityLabel,
            Summary = item.Summary,
            NotificationTitle = item.NotificationTitle,
            RecipientName = item.RecipientName,
            RecipientEmail = item.RecipientEmail,
            RecipientRole = item.RecipientRole,
            OldValue = ParseJson(auditLog.OldValue),
            NewValue = ParseJson(auditLog.NewValue)
        };
    }

    private static void ValidateFilters(ModerationHistoryQuery query)
    {
        if (!string.IsNullOrWhiteSpace(query.EntityType) && !EntityTypes.Contains(query.EntityType.Trim()))
            throw new InvalidOperationException("Loại đối tượng kiểm duyệt không hợp lệ.");
        if (!string.IsNullOrWhiteSpace(query.Action) && !query.Action.StartsWith(ModerationAuditActions.Prefix, StringComparison.Ordinal))
            throw new InvalidOperationException("Hành động kiểm duyệt không hợp lệ.");
        if (query.FromDateUtc.HasValue && query.ToDateUtc.HasValue && query.FromDateUtc > query.ToDateUtc)
            throw new InvalidOperationException("Khoảng thời gian lọc không hợp lệ.");
    }

    private static ModerationHistoryListItemResponse MapListItem(AuditLog auditLog)
    {
        var displayName = $"{auditLog.User?.FirstName} {auditLog.User?.LastName}".Trim();
        var entityLabel = GetEntityLabel(auditLog.NewValue) ?? GetEntityLabel(auditLog.OldValue) ?? auditLog.EntityId?.ToString() ?? string.Empty;
        var notification = GetNotificationMetadata(auditLog);
        var actionLabel = GetActionLabel(auditLog.Action);
        return new ModerationHistoryListItemResponse
        {
            Id = auditLog.Id,
            CreatedAt = auditLog.CreatedAt,
            ModeratorUserId = auditLog.UserId,
            ModeratorName = string.IsNullOrWhiteSpace(displayName) ? auditLog.User?.Email ?? "Không xác định" : displayName,
            ModeratorEmail = auditLog.User?.Email ?? string.Empty,
            Action = auditLog.Action,
            ActionLabel = actionLabel,
            EntityType = auditLog.EntityType ?? string.Empty,
            EntityId = auditLog.EntityId,
            EntityLabel = entityLabel,
            Summary = BuildSummary(actionLabel, entityLabel, notification),
            NotificationTitle = notification?.Title,
            RecipientName = notification?.RecipientName,
            RecipientEmail = notification?.RecipientEmail,
            RecipientRole = notification?.RecipientRole
        };
    }

    private static string GetActionLabel(string action) => action switch
    {
        ModerationAuditActions.CareRequestApproved => "Duyệt yêu cầu chăm sóc",
        ModerationAuditActions.CareRequestRejected => "Từ chối yêu cầu chăm sóc",
        ModerationAuditActions.CareRequestDeactivated => "Vô hiệu hóa yêu cầu chăm sóc",
        ModerationAuditActions.VerificationApproved => "Duyệt xác minh Caregiver",
        ModerationAuditActions.VerificationRejected => "Từ chối xác minh Caregiver",
        ModerationAuditActions.ReportResolved => "Xử lý báo cáo",
        ModerationAuditActions.AccountStatusChanged => "Khóa hoặc mở khóa tài khoản",
        ModerationAuditActions.ReportActivated => "Kích hoạt báo cáo",
        ModerationAuditActions.ReportDeactivated => "Vô hiệu hóa báo cáo",
        ModerationAuditActions.NotificationSent => "Gửi thông báo trực tiếp",
        ModerationAuditActions.BlogCreated => "Tạo bài viết",
        ModerationAuditActions.BlogUpdated => "Cập nhật bài viết",
        ModerationAuditActions.BlogActivated => "Kích hoạt bài viết",
        ModerationAuditActions.BlogDeactivated => "Vô hiệu hóa bài viết",
        ModerationAuditActions.FaqCreated => "Tạo FAQ",
        ModerationAuditActions.FaqUpdated => "Cập nhật FAQ",
        ModerationAuditActions.FaqActivated => "Kích hoạt FAQ",
        ModerationAuditActions.FaqDeactivated => "Vô hiệu hóa FAQ",
        ModerationAuditActions.BlogCategoryCreated => "Tạo danh mục blog",
        ModerationAuditActions.BlogCategoryUpdated => "Cập nhật danh mục blog",
        ModerationAuditActions.BlogCategoryActivated => "Kích hoạt danh mục blog",
        ModerationAuditActions.BlogCategoryDeactivated => "Vô hiệu hóa danh mục blog",
        _ => action
    };

    private static string? GetEntityLabel(string? json)
    {
        var element = ParseJson(json);
        if (!element.HasValue || element.Value.ValueKind != JsonValueKind.Object)
            return null;

        foreach (var propertyName in new[] { "title", "question", "caregiverName", "categoryName", "entityLabel" })
        {
            if (element.Value.TryGetProperty(propertyName, out var property) && property.ValueKind == JsonValueKind.String)
                return property.GetString();
        }

        return null;
    }

    private static NotificationHistoryMetadata? GetNotificationMetadata(AuditLog auditLog)
    {
        if (auditLog.EntityType != "Notification" || auditLog.Action != ModerationAuditActions.NotificationSent)
            return null;

        var element = ParseJson(auditLog.NewValue);
        if (!element.HasValue || element.Value.ValueKind != JsonValueKind.Object)
            return new NotificationHistoryMetadata();

        return new NotificationHistoryMetadata
        {
            Title = GetStringProperty(element.Value, "title"),
            RecipientName = GetStringProperty(element.Value, "recipientName"),
            RecipientEmail = GetStringProperty(element.Value, "recipientEmail"),
            RecipientRole = GetStringProperty(element.Value, "recipientRole")
        };
    }

    private static string BuildSummary(string actionLabel, string entityLabel, NotificationHistoryMetadata? notification)
    {
        if (notification == null)
            return $"{actionLabel}: {entityLabel}";

        var title = notification.Title ?? entityLabel;
        var recipient = notification.RecipientName ?? notification.RecipientEmail;
        return string.IsNullOrWhiteSpace(recipient)
            ? $"{actionLabel}: {title}"
            : $"{actionLabel}: {title} - gửi đến {recipient}";
    }

    private static string? GetStringProperty(JsonElement element, string propertyName) =>
        element.TryGetProperty(propertyName, out var property) && property.ValueKind == JsonValueKind.String
            ? property.GetString()
            : null;

    private static JsonElement? ParseJson(string? json)
    {
        if (string.IsNullOrWhiteSpace(json))
            return null;
        try
        {
            using var document = JsonDocument.Parse(json);
            return document.RootElement.Clone();
        }
        catch (JsonException)
        {
            return null;
        }
    }

    private sealed class NotificationHistoryMetadata
    {
        public string? Title { get; init; }
        public string? RecipientName { get; init; }
        public string? RecipientEmail { get; init; }
        public string? RecipientRole { get; init; }
    }
}
