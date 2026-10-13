using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CustomerSupportRequestService : ICustomerSupportRequestService
{
    private const int OverdueThresholdHours = 48;
    private static readonly IReadOnlyDictionary<string, string> RelatedEntityTypes =
        new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
        {
            ["User"] = "User",
            ["CareRequest"] = "CareRequest",
            ["CareApplication"] = "CareApplication",
            ["BookingRecord"] = "BookingRecord",
            ["Contract"] = "Contract",
            ["UserSubscription"] = "UserSubscription"
        };

    private readonly ICustomerSupportRequestRepository _repository;
    private readonly IAuditLogService _auditLogService;

    public CustomerSupportRequestService(
        ICustomerSupportRequestRepository repository,
        IAuditLogService auditLogService)
    {
        _repository = repository;
        _auditLogService = auditLogService;
    }

    public async Task<CustomerSupportRequestListResponse> GetRequestsAsync(
        Guid supportUserId,
        CustomerSupportRequestListQuery query)
    {
        ValidateListQuery(query);
        var (items, total) = await _repository.GetRequestsAsync(query, supportUserId, GetOverdueThresholdUtc());
        return new CustomerSupportRequestListResponse
        {
            Total = total,
            Page = query.Page,
            PageSize = query.PageSize,
            Items = items.Select(MapListItem).ToList()
        };
    }

    public async Task<CustomerSupportRequestDetailResponse?> GetRequestDetailAsync(Guid requestId)
    {
        var request = await _repository.GetRequestByIdAsync(requestId);
        return request == null ? null : MapDetail(request);
    }

    public async Task<CustomerSupportRequestDetailResponse> CreateRequestAsync(
        Guid supportUserId,
        CreateCustomerSupportRequest request)
    {
        ValidateCreateRequest(request);
        var requester = await _repository.GetActiveUserWithRolesAsync(request.RequesterUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy tài khoản khách hàng đang hoạt động.");
        if (!HasCustomerRole(requester))
            throw new InvalidOperationException("Yêu cầu hỗ trợ chỉ có thể được tạo cho Family hoặc Caregiver.");

        var (relatedEntityType, relatedEntityId) = await ValidateRelatedEntityAsync(
            request.RelatedEntityType,
            request.RelatedEntityId);
        var nowUtc = DateTime.UtcNow;
        var supportRequest = new CustomerSupportRequest
        {
            Id = Guid.NewGuid(),
            RequesterUserId = requester.Id,
            RelatedEntityType = relatedEntityType,
            RelatedEntityId = relatedEntityId,
            Category = request.Category.Trim(),
            Subject = request.Subject.Trim(),
            Description = request.Description.Trim(),
            Status = (int)CustomerSupportRequestStatus.Received,
            CreatedAt = nowUtc,
            CreatedBy = supportUserId,
            IsDeleted = false
        };

        _repository.AddRequest(supportRequest);
        _auditLogService.Record(
            supportUserId,
            CustomerSupportAuditActions.Created,
            "CustomerSupportRequest",
            supportRequest.Id,
            newValue: new
            {
                requesterUserId = supportRequest.RequesterUserId,
                supportRequest.Category,
                supportRequest.Subject,
                supportRequest.RelatedEntityType,
                supportRequest.RelatedEntityId,
                status = "received"
            });
        await _repository.SaveChangesAsync();

        return await GetRequiredDetailAsync(supportRequest.Id);
    }

    public async Task<CustomerSupportRequestDetailResponse> AssignRequestAsync(
        Guid requestId,
        Guid supportUserId,
        AssignCustomerSupportRequest request)
    {
        if (request.AssignedSupportUserId == Guid.Empty)
            throw new ArgumentException("Cần chọn nhân viên Customer Support phụ trách.");

        var supportRequest = await GetOpenRequestForUpdateAsync(requestId);
        var assignee = await _repository.GetActiveUserWithRolesAsync(request.AssignedSupportUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy tài khoản Customer Support đang hoạt động.");
        if (!HasSupportRole(assignee))
            throw new InvalidOperationException("Chỉ có thể phân công cho tài khoản Customer Support.");

        if (supportRequest.AssignedSupportUserId != assignee.Id)
        {
            var oldAssigneeUserId = supportRequest.AssignedSupportUserId;
            supportRequest.AssignedSupportUserId = assignee.Id;
            supportRequest.UpdatedAt = DateTime.UtcNow;
            supportRequest.UpdatedBy = supportUserId;
            _auditLogService.Record(
                supportUserId,
                CustomerSupportAuditActions.Assigned,
                "CustomerSupportRequest",
                supportRequest.Id,
                oldValue: new { assignedSupportUserId = oldAssigneeUserId },
                newValue: new { assignedSupportUserId = assignee.Id });
            await _repository.SaveChangesAsync();
        }

        return await GetRequiredDetailAsync(requestId);
    }

    public async Task<CustomerSupportRequestDetailResponse> UpdateStatusAsync(
        Guid requestId,
        Guid supportUserId,
        UpdateCustomerSupportRequestStatus request)
    {
        var targetStatus = NormalizeStatus(request.Status)
            ?? throw new ArgumentException("Trạng thái yêu cầu hỗ trợ là bắt buộc.");
        var supportRequest = await GetOpenRequestForUpdateAsync(requestId);
        if (targetStatus != supportRequest.Status + 1)
            throw new InvalidOperationException("Yêu cầu hỗ trợ phải được xử lý theo thứ tự Received → In Progress → Resolved → Closed.");

        var resolution = string.IsNullOrWhiteSpace(request.Resolution) ? null : request.Resolution.Trim();
        if (targetStatus == (int)CustomerSupportRequestStatus.Resolved && string.IsNullOrWhiteSpace(resolution))
            throw new ArgumentException("Cần nhập kết quả xử lý trước khi chuyển yêu cầu sang Resolved.");
        if (resolution?.Length > 2000)
            throw new ArgumentException("Kết quả xử lý không được vượt quá 2000 ký tự.");

        var oldStatus = supportRequest.Status;
        var nowUtc = DateTime.UtcNow;
        supportRequest.Status = targetStatus;
        supportRequest.UpdatedAt = nowUtc;
        supportRequest.UpdatedBy = supportUserId;
        if (targetStatus == (int)CustomerSupportRequestStatus.Resolved)
        {
            supportRequest.Resolution = resolution;
            supportRequest.ResolvedAt = nowUtc;
        }
        else if (targetStatus == (int)CustomerSupportRequestStatus.Closed)
        {
            supportRequest.ClosedAt = nowUtc;
        }

        _auditLogService.Record(
            supportUserId,
            CustomerSupportAuditActions.StatusChanged,
            "CustomerSupportRequest",
            supportRequest.Id,
            oldValue: new { status = ToStatusName(oldStatus) },
            newValue: new
            {
                status = ToStatusName(targetStatus),
                resolution = targetStatus == (int)CustomerSupportRequestStatus.Resolved ? supportRequest.Resolution : null
            });
        await _repository.SaveChangesAsync();

        return await GetRequiredDetailAsync(requestId);
    }

    public async Task<CustomerSupportRequestNoteResponse> AddNoteAsync(
        Guid requestId,
        Guid supportUserId,
        AddCustomerSupportRequestNote request)
    {
        var content = request.Content?.Trim() ?? string.Empty;
        if (content.Length is < 1 or > 4000)
            throw new ArgumentException("Nội dung ghi chú phải có từ 1 đến 4000 ký tự.");

        await GetOpenRequestForUpdateAsync(requestId);
        var nowUtc = DateTime.UtcNow;
        var note = new CustomerSupportRequestNote
        {
            Id = Guid.NewGuid(),
            CustomerSupportRequestId = requestId,
            AuthorUserId = supportUserId,
            Content = content,
            IsInternal = request.IsInternal,
            CreatedAt = nowUtc,
            CreatedBy = supportUserId,
            IsDeleted = false
        };

        _repository.AddNote(note);
        _auditLogService.Record(
            supportUserId,
            CustomerSupportAuditActions.NoteAdded,
            "CustomerSupportRequest",
            requestId,
            newValue: new { noteId = note.Id, note.IsInternal, contentLength = note.Content.Length });
        await _repository.SaveChangesAsync();

        var detail = await GetRequiredDetailAsync(requestId);
        return detail.Notes.Single(item => item.Id == note.Id);
    }

    private async Task<CustomerSupportRequest> GetOpenRequestForUpdateAsync(Guid requestId)
    {
        var supportRequest = await _repository.GetRequestForUpdateAsync(requestId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu hỗ trợ.");
        if (supportRequest.Status == (int)CustomerSupportRequestStatus.Closed)
            throw new InvalidOperationException("Yêu cầu hỗ trợ đã đóng và không thể chỉnh sửa.");
        return supportRequest;
    }

    private async Task<CustomerSupportRequestDetailResponse> GetRequiredDetailAsync(Guid requestId) =>
        await GetRequestDetailAsync(requestId)
        ?? throw new InvalidOperationException("Không thể tải lại yêu cầu hỗ trợ.");

    private static void ValidateListQuery(CustomerSupportRequestListQuery query)
    {
        if (query.CreatedFrom.HasValue && query.CreatedTo.HasValue && query.CreatedFrom > query.CreatedTo)
            throw new ArgumentException("Ngày tạo từ phải nhỏ hơn hoặc bằng ngày tạo đến.");

        query.StatusValue = NormalizeStatus(query.Status);
        query.Search = string.IsNullOrWhiteSpace(query.Search) ? null : query.Search.Trim();
        query.Page = Math.Max(query.Page, 1);
        query.PageSize = Math.Clamp(query.PageSize, 1, 100);
    }

    private static void ValidateCreateRequest(CreateCustomerSupportRequest request)
    {
        if (request.RequesterUserId == Guid.Empty)
            throw new ArgumentException("Cần chọn khách hàng gửi yêu cầu hỗ trợ.");
        if (string.IsNullOrWhiteSpace(request.Category) || request.Category.Trim().Length is < 2 or > 100)
            throw new ArgumentException("Category phải có từ 2 đến 100 ký tự.");
        if (string.IsNullOrWhiteSpace(request.Subject) || request.Subject.Trim().Length is < 2 or > 400)
            throw new ArgumentException("Subject phải có từ 2 đến 400 ký tự.");
        if (string.IsNullOrWhiteSpace(request.Description) || request.Description.Trim().Length is < 5 or > 4000)
            throw new ArgumentException("Description phải có từ 5 đến 4000 ký tự.");
    }

    private async Task<(string? RelatedEntityType, Guid? RelatedEntityId)> ValidateRelatedEntityAsync(
        string? relatedEntityType,
        Guid? relatedEntityId)
    {
        if (string.IsNullOrWhiteSpace(relatedEntityType) && !relatedEntityId.HasValue)
            return (null, null);
        if (string.IsNullOrWhiteSpace(relatedEntityType) || !relatedEntityId.HasValue || relatedEntityId == Guid.Empty)
            throw new ArgumentException("RelatedEntityType và RelatedEntityId phải được cung cấp cùng nhau.");

        if (!RelatedEntityTypes.TryGetValue(relatedEntityType.Trim(), out var canonicalType))
            throw new ArgumentException("RelatedEntityType không hợp lệ.");
        if (!await _repository.RelatedEntityExistsAsync(canonicalType, relatedEntityId.Value))
            throw new KeyNotFoundException("Không tìm thấy dữ liệu liên quan.");

        return (canonicalType, relatedEntityId);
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

    private static bool HasSupportRole(User user) => user.UserRoles.Any(userRole =>
        !userRole.IsDeleted && !userRole.Role.IsDeleted && userRole.Role.Name == "CustomerSupport");

    private static CustomerSupportRequestListItemResponse MapListItem(CustomerSupportRequest request)
    {
        var (status, label) = GetStatus(request.Status);
        return new CustomerSupportRequestListItemResponse
        {
            Id = request.Id,
            Category = request.Category,
            Subject = request.Subject,
            Status = status,
            StatusLabel = label,
            CreatedAt = request.CreatedAt,
            ResolvedAt = request.ResolvedAt,
            ClosedAt = request.ClosedAt,
            IsOverdue = request.Status <= (int)CustomerSupportRequestStatus.InProgress &&
                        request.CreatedAt <= GetOverdueThresholdUtc(),
            Requester = MapUser(request.RequesterUser),
            AssignedSupport = request.AssignedSupportUser == null ? null : MapUser(request.AssignedSupportUser)
        };
    }

    private static CustomerSupportRequestDetailResponse MapDetail(CustomerSupportRequest request)
    {
        var listItem = MapListItem(request);
        return new CustomerSupportRequestDetailResponse
        {
            Id = listItem.Id,
            Category = listItem.Category,
            Subject = listItem.Subject,
            Status = listItem.Status,
            StatusLabel = listItem.StatusLabel,
            CreatedAt = listItem.CreatedAt,
            ResolvedAt = listItem.ResolvedAt,
            ClosedAt = listItem.ClosedAt,
            IsOverdue = listItem.IsOverdue,
            Requester = listItem.Requester,
            AssignedSupport = listItem.AssignedSupport,
            Description = request.Description,
            Resolution = request.Resolution,
            RelatedEntityId = request.RelatedEntityId,
            RelatedEntityType = request.RelatedEntityType,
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
                .ToList(),
            Timeline = BuildTimeline(request)
        };
    }

    private static IReadOnlyList<CustomerSupportRequestTimelineItemResponse> BuildTimeline(CustomerSupportRequest request)
    {
        var timeline = new List<CustomerSupportRequestTimelineItemResponse>
        {
            new() { EventType = "request_created", Description = "Yêu cầu hỗ trợ được tạo.", OccurredAt = request.CreatedAt }
        };

        timeline.AddRange(request.CustomerSupportRequestNotes.Select(note => new CustomerSupportRequestTimelineItemResponse
        {
            EventType = note.IsInternal ? "internal_note" : "response_note",
            Description = note.IsInternal ? "Đã thêm ghi chú nội bộ." : "Đã thêm phản hồi hỗ trợ.",
            OccurredAt = note.CreatedAt
        }));
        if (request.ResolvedAt.HasValue)
            timeline.Add(new CustomerSupportRequestTimelineItemResponse
            {
                EventType = "request_resolved", Description = "Yêu cầu hỗ trợ đã được giải quyết.", OccurredAt = request.ResolvedAt.Value
            });
        if (request.ClosedAt.HasValue)
            timeline.Add(new CustomerSupportRequestTimelineItemResponse
            {
                EventType = "request_closed", Description = "Yêu cầu hỗ trợ đã được đóng.", OccurredAt = request.ClosedAt.Value
            });

        return timeline.OrderBy(item => item.OccurredAt).ToList();
    }

    private static CustomerSupportUserResponse MapUser(User user) => new()
    {
        Id = user.Id,
        FullName = $"{user.FirstName} {user.LastName}".Trim(),
        Email = user.Email,
        PhoneNumber = user.PhoneNumber
    };

    private static (string Status, string Label) GetStatus(int status) => status switch
    {
        (int)CustomerSupportRequestStatus.Received => ("received", "Đã tiếp nhận"),
        (int)CustomerSupportRequestStatus.InProgress => ("in_progress", "Đang xử lý"),
        (int)CustomerSupportRequestStatus.Resolved => ("resolved", "Đã giải quyết"),
        (int)CustomerSupportRequestStatus.Closed => ("closed", "Đã đóng"),
        _ => ("unknown", "Không xác định")
    };

    private static string ToStatusName(int status) => GetStatus(status).Status;

    private static DateTime GetOverdueThresholdUtc() => DateTime.UtcNow.AddHours(-OverdueThresholdHours);
}
