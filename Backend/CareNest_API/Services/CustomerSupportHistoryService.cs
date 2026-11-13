using System.Text.Json;
using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CustomerSupportHistoryService(ICustomerSupportHistoryRepository repository) : ICustomerSupportHistoryService
{
    public async Task<CustomerSupportHistoryResponse> GetHistoryAsync(
        Guid customerUserId,
        CustomerSupportHistoryQuery query)
    {
        ValidateQuery(query);
        var customer = await repository.GetCustomerWithRolesAsync(customerUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy khách hàng.");
        if (!HasCustomerRole(customer))
            throw new InvalidOperationException("Chỉ có thể xem lịch sử hỗ trợ của Family hoặc Caregiver.");

        var summary = await repository.GetSummaryAsync(customerUserId, query);
        var (requests, total) = await repository.GetPagedRequestsAsync(customerUserId, query);
        var requestIds = requests.Select(request => request.Id).ToList();
        var accountStatusLogs = await repository.GetAccountStatusHistoryAsync(customerUserId, query);
        var supportAuditLogs = await repository.GetSupportRequestAuditLogsAsync(requestIds, query);
        var loginAssistanceAuditLogs = await repository.GetLoginAssistanceAuditLogsAsync(customerUserId, query);
        var directNotificationAuditLogs = await repository.GetDirectNotificationAuditLogsAsync(customerUserId, query);

        return new CustomerSupportHistoryResponse
        {
            Customer = MapCustomer(customer),
            Summary = new CustomerSupportHistorySummaryResponse
            {
                TotalRequests = summary.Total,
                OpenRequests = summary.Received + summary.InProgress,
                ReceivedRequests = summary.Received,
                InProgressRequests = summary.InProgress,
                ResolvedRequests = summary.Resolved,
                ClosedRequests = summary.Closed
            },
            Tickets = new CustomerSupportHistoryTicketPageResponse
            {
                Total = total,
                Page = query.Page,
                PageSize = query.PageSize,
                Items = requests.Select(MapTicket).ToList()
            },
            AccountStatusHistory = accountStatusLogs.Select(MapAccountStatusHistory).ToList(),
            Timeline = BuildTimeline(
                requests,
                supportAuditLogs,
                accountStatusLogs,
                loginAssistanceAuditLogs,
                directNotificationAuditLogs)
        };
    }

    private static void ValidateQuery(CustomerSupportHistoryQuery query)
    {
        if (query.FromDate.HasValue && query.ToDate.HasValue && query.FromDate > query.ToDate)
            throw new ArgumentException("Từ ngày phải nhỏ hơn hoặc bằng đến ngày.");

        query.StatusValue = NormalizeStatus(query.Status);
        query.Page = Math.Max(query.Page, 1);
        query.PageSize = Math.Clamp(query.PageSize, 1, 100);
    }

    private static int? NormalizeStatus(string? status)
    {
        if (string.IsNullOrWhiteSpace(status))
            return null;

        return status.Trim().ToLowerInvariant() switch
        {
            "received" => (int)CustomerSupportRequestStatus.Received,
            "in_progress" or "inprogress" => (int)CustomerSupportRequestStatus.InProgress,
            "resolved" => (int)CustomerSupportRequestStatus.Resolved,
            "closed" => (int)CustomerSupportRequestStatus.Closed,
            _ => throw new ArgumentException("Status không hợp lệ. Dùng received, in_progress, resolved hoặc closed.")
        };
    }

    private static bool HasCustomerRole(User user) => user.UserRoles.Any(userRole =>
        !userRole.IsDeleted && !userRole.Role.IsDeleted &&
        (userRole.Role.Name == "Family" || userRole.Role.Name == "Caregiver"));

    private static CustomerSupportHistoryCustomerResponse MapCustomer(User user) => new()
    {
        Id = user.Id,
        FullName = $"{user.FirstName} {user.LastName}".Trim(),
        Email = user.Email,
        PhoneNumber = user.PhoneNumber,
        Roles = user.UserRoles
            .Where(userRole => !userRole.IsDeleted && !userRole.Role.IsDeleted)
            .Select(userRole => userRole.Role.Name)
            .OrderBy(role => role)
            .ToList(),
        Status = user.Status,
        StatusLabel = GetAccountStatusLabel(user.Status),
        EmailConfirmed = user.EmailConfirmed,
        LastLoginAt = user.LastLoginAt,
        CreatedAt = user.CreatedAt
    };

    private static CustomerSupportHistoryTicketResponse MapTicket(CustomerSupportRequest request)
    {
        var (status, statusLabel) = GetSupportRequestStatus(request.Status);
        return new CustomerSupportHistoryTicketResponse
        {
            Id = request.Id,
            Category = request.Category,
            Subject = request.Subject,
            Description = request.Description,
            Status = status,
            StatusLabel = statusLabel,
            Resolution = request.Resolution,
            CreatedAt = request.CreatedAt,
            ResolvedAt = request.ResolvedAt,
            ClosedAt = request.ClosedAt,
            AssignedSupport = request.AssignedSupportUser == null ? null : MapUser(request.AssignedSupportUser),
            Notes = request.CustomerSupportRequestNotes
                .OrderBy(note => note.CreatedAt)
                .Select(note => new CustomerSupportRequestNoteResponse
                {
                    Id = note.Id,
                    Content = note.Content,
                    IsInternal = note.IsInternal,
                    CreatedAt = note.CreatedAt,
                    Author = MapUser(note.AuthorUser)
                })
                .ToList()
        };
    }

    private static CustomerSupportAccountStatusHistoryItemResponse MapAccountStatusHistory(AuditLog auditLog)
    {
        var previousStatus = GetJsonIntProperty(auditLog.OldValue, "status");
        var newStatus = GetJsonIntProperty(auditLog.NewValue, "status");
        return new CustomerSupportAccountStatusHistoryItemResponse
        {
            Id = auditLog.Id,
            PreviousStatus = previousStatus,
            PreviousStatusLabel = GetAccountStatusLabel(previousStatus),
            NewStatus = newStatus,
            NewStatusLabel = GetAccountStatusLabel(newStatus),
            Reason = GetJsonStringProperty(auditLog.NewValue, "reason") ?? string.Empty,
            ChangedByName = GetActorName(auditLog),
            ChangedByEmail = auditLog.User?.Email ?? string.Empty,
            ChangedAt = auditLog.CreatedAt
        };
    }

    private static IReadOnlyList<CustomerSupportHistoryTimelineItemResponse> BuildTimeline(
        IEnumerable<CustomerSupportRequest> requests,
        IEnumerable<AuditLog> supportAuditLogs,
        IEnumerable<AuditLog> accountStatusLogs,
        IEnumerable<AuditLog> loginAssistanceAuditLogs,
        IEnumerable<AuditLog> directNotificationAuditLogs)
    {
        var timeline = new List<CustomerSupportHistoryTimelineItemResponse>();
        foreach (var request in requests)
        {
            timeline.Add(new CustomerSupportHistoryTimelineItemResponse
            {
                EventType = "support_request_created",
                Description = $"Đã tạo yêu cầu hỗ trợ: {request.Subject}",
                OccurredAt = request.CreatedAt,
                SupportRequestId = request.Id
            });

            foreach (var note in request.CustomerSupportRequestNotes)
            {
                timeline.Add(new CustomerSupportHistoryTimelineItemResponse
                {
                    EventType = note.IsInternal ? "internal_note" : "customer_response",
                    Description = note.IsInternal
                        ? "Đã thêm ghi chú nội bộ cho yêu cầu hỗ trợ."
                        : "Đã gửi phản hồi hỗ trợ đến khách hàng.",
                    OccurredAt = note.CreatedAt,
                    SupportRequestId = request.Id
                });
            }
        }

        foreach (var auditLog in supportAuditLogs)
        {
            var description = auditLog.Action switch
            {
                CustomerSupportAuditActions.Assigned => $"{GetActorName(auditLog)} đã phân công yêu cầu hỗ trợ.",
                CustomerSupportAuditActions.StatusChanged =>
                    $"{GetActorName(auditLog)} đã chuyển trạng thái yêu cầu sang {GetJsonStringProperty(auditLog.NewValue, "status") ?? "không xác định"}.",
                _ => string.Empty
            };
            if (!string.IsNullOrEmpty(description))
            {
                timeline.Add(new CustomerSupportHistoryTimelineItemResponse
                {
                    EventType = auditLog.Action == CustomerSupportAuditActions.Assigned ? "request_assigned" : "request_status_changed",
                    Description = description,
                    OccurredAt = auditLog.CreatedAt,
                    SupportRequestId = auditLog.EntityId
                });
            }
        }

        foreach (var auditLog in accountStatusLogs)
        {
            var newStatus = GetJsonIntProperty(auditLog.NewValue, "status");
            var reason = GetJsonStringProperty(auditLog.NewValue, "reason");
            timeline.Add(new CustomerSupportHistoryTimelineItemResponse
            {
                EventType = "account_status_changed",
                Description = $"{GetActorName(auditLog)} đã thay đổi trạng thái tài khoản thành {GetAccountStatusLabel(newStatus)}" +
                              (string.IsNullOrWhiteSpace(reason) ? "." : $". Lý do: {reason}"),
                OccurredAt = auditLog.CreatedAt
            });
        }

        foreach (var auditLog in loginAssistanceAuditLogs)
        {
            var reason = GetJsonStringProperty(auditLog.NewValue, "reason");
            var description = auditLog.Action switch
            {
                CustomerSupportLoginAssistanceAuditActions.LoginAssistanceViewed =>
                    $"{GetActorName(auditLog)} đã tra cứu tình trạng đăng nhập của khách hàng.",
                CustomerSupportLoginAssistanceAuditActions.VerificationOtpResent =>
                    $"{GetActorName(auditLog)} đã gửi lại OTP xác thực email" +
                    (string.IsNullOrWhiteSpace(reason) ? "." : $". Lý do: {reason}"),
                CustomerSupportLoginAssistanceAuditActions.PasswordResetOtpSent =>
                    $"{GetActorName(auditLog)} đã gửi OTP đặt lại mật khẩu" +
                    (string.IsNullOrWhiteSpace(reason) ? "." : $". Lý do: {reason}"),
                _ => string.Empty
            };
            if (!string.IsNullOrEmpty(description))
            {
                timeline.Add(new CustomerSupportHistoryTimelineItemResponse
                {
                    EventType = auditLog.Action switch
                    {
                        CustomerSupportLoginAssistanceAuditActions.LoginAssistanceViewed => "login_assistance_viewed",
                        CustomerSupportLoginAssistanceAuditActions.VerificationOtpResent => "verification_otp_resent",
                        _ => "password_reset_otp_sent"
                    },
                    Description = description,
                    OccurredAt = auditLog.CreatedAt,
                    SupportRequestId = GetJsonGuidProperty(auditLog.NewValue, "customerSupportRequestId")
                });
            }
        }

        foreach (var auditLog in directNotificationAuditLogs)
        {
            var title = GetJsonStringProperty(auditLog.NewValue, "title");
            timeline.Add(new CustomerSupportHistoryTimelineItemResponse
            {
                EventType = "support_notification_sent",
                Description = $"{GetActorName(auditLog)} đã gửi thông báo hỗ trợ" +
                              (string.IsNullOrWhiteSpace(title) ? "." : $": {title}"),
                OccurredAt = auditLog.CreatedAt,
                SupportRequestId = GetJsonGuidProperty(auditLog.NewValue, "customerSupportRequestId")
            });
        }

        return timeline
            .OrderByDescending(item => item.OccurredAt)
            .Take(200)
            .ToList();
    }

    private static CustomerSupportUserResponse MapUser(User user) => new()
    {
        Id = user.Id,
        FullName = $"{user.FirstName} {user.LastName}".Trim(),
        Email = user.Email,
        PhoneNumber = user.PhoneNumber
    };

    private static string GetActorName(AuditLog auditLog)
    {
        var name = $"{auditLog.User?.FirstName} {auditLog.User?.LastName}".Trim();
        return string.IsNullOrWhiteSpace(name) ? auditLog.User?.Email ?? "Hệ thống" : name;
    }

    private static (string Status, string Label) GetSupportRequestStatus(int status) => status switch
    {
        (int)CustomerSupportRequestStatus.Received => ("received", "Đã tiếp nhận"),
        (int)CustomerSupportRequestStatus.InProgress => ("in_progress", "Đang xử lý"),
        (int)CustomerSupportRequestStatus.Resolved => ("resolved", "Đã giải quyết"),
        (int)CustomerSupportRequestStatus.Closed => ("closed", "Đã đóng"),
        _ => ("unknown", "Không xác định")
    };

    private static string GetAccountStatusLabel(int status) => status switch
    {
        (int)UserStatus.Active => "Đang hoạt động",
        (int)UserStatus.Inactive => "Đã khóa",
        (int)UserStatus.Pending => "Chờ xác thực",
        (int)UserStatus.Banned => "Bị cấm",
        _ => "Không xác định"
    };

    private static int GetJsonIntProperty(string? json, string propertyName)
    {
        if (string.IsNullOrWhiteSpace(json))
            return 0;
        try
        {
            using var document = JsonDocument.Parse(json);
            return document.RootElement.TryGetProperty(propertyName, out var property) && property.TryGetInt32(out var value)
                ? value
                : 0;
        }
        catch (JsonException)
        {
            return 0;
        }
    }

    private static string? GetJsonStringProperty(string? json, string propertyName)
    {
        if (string.IsNullOrWhiteSpace(json))
            return null;
        try
        {
            using var document = JsonDocument.Parse(json);
            return document.RootElement.TryGetProperty(propertyName, out var property) &&
                   property.ValueKind == JsonValueKind.String
                ? property.GetString()
                : null;
        }
        catch (JsonException)
        {
            return null;
        }
    }

    private static Guid? GetJsonGuidProperty(string? json, string propertyName)
    {
        var value = GetJsonStringProperty(json, propertyName);
        return Guid.TryParse(value, out var result) ? result : null;
    }
}
