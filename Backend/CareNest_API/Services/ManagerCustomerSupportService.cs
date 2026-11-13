using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class ManagerCustomerSupportService : IManagerCustomerSupportService
{
    private const int OverdueThresholdHours = 48;
    private readonly IManagerCustomerSupportRepository _repository;

    public ManagerCustomerSupportService(IManagerCustomerSupportRepository repository) => _repository = repository;

    public Task<ManagerCustomerSupportOverviewResponse> GetOverviewAsync() =>
        _repository.GetOverviewAsync(GetOverdueThresholdUtc());

    public async Task<ManagerCustomerSupportListResponse> GetRequestsAsync(ManagerCustomerSupportListQuery query)
    {
        ValidateQuery(query);
        var (items, total) = await _repository.GetRequestsAsync(query, GetOverdueThresholdUtc());

        return new ManagerCustomerSupportListResponse
        {
            Total = total,
            Page = query.Page,
            PageSize = query.PageSize,
            Items = items.Select(MapRequest).ToList()
        };
    }

    public async Task<ManagerCustomerSupportRequestDetailResponse?> GetRequestDetailAsync(Guid requestId)
    {
        var request = await _repository.GetRequestByIdAsync(requestId);
        if (request == null)
            return null;

        var result = MapRequest(request);
        return new ManagerCustomerSupportRequestDetailResponse
        {
            Id = result.Id,
            Category = result.Category,
            Subject = result.Subject,
            Status = result.Status,
            StatusLabel = result.StatusLabel,
            CreatedAt = result.CreatedAt,
            ResolvedAt = result.ResolvedAt,
            ClosedAt = result.ClosedAt,
            IsOverdue = result.IsOverdue,
            Requester = result.Requester,
            AssignedSupport = result.AssignedSupport,
            Description = request.Description,
            Resolution = request.Resolution,
            RelatedEntityId = request.RelatedEntityId,
            RelatedEntityType = request.RelatedEntityType,
            Notes = request.CustomerSupportRequestNotes
                .OrderBy(note => note.CreatedAt)
                .Select(note => new ManagerCustomerSupportNoteResponse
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

    public async Task<IReadOnlyList<ManagerCustomerSupportStaffPerformanceResponse>> GetStaffPerformanceAsync()
    {
        var results = await _repository.GetStaffPerformanceAsync(GetOverdueThresholdUtc());
        foreach (var result in results)
        {
            result.AverageResolutionHours = result.AverageResolutionHours is null
                ? null
                : Math.Round(result.AverageResolutionHours.Value, 2);
            result.CompletionRatePercent = result.TotalAssignedRequests == 0
                ? 0
                : Math.Round(result.CompletedRequests * 100d / result.TotalAssignedRequests, 2);
        }

        return results;
    }

    private static void ValidateQuery(ManagerCustomerSupportListQuery query)
    {
        if (query.CreatedFrom.HasValue && query.CreatedTo.HasValue && query.CreatedFrom > query.CreatedTo)
            throw new ArgumentException("Ngày tạo từ phải nhỏ hơn hoặc bằng ngày tạo đến.");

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

    private static ManagerCustomerSupportRequestListItemResponse MapRequest(CustomerSupportRequest request)
    {
        var (status, label) = GetStatus(request.Status);
        return new ManagerCustomerSupportRequestListItemResponse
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

    private static IReadOnlyList<ManagerCustomerSupportTimelineItemResponse> BuildTimeline(CustomerSupportRequest request)
    {
        var timeline = new List<ManagerCustomerSupportTimelineItemResponse>
        {
            new()
            {
                EventType = "request_created",
                Description = "Yêu cầu hỗ trợ được tạo.",
                OccurredAt = request.CreatedAt
            }
        };

        foreach (var note in request.CustomerSupportRequestNotes)
        {
            timeline.Add(new ManagerCustomerSupportTimelineItemResponse
            {
                EventType = note.IsInternal ? "internal_note" : "response_note",
                Description = note.IsInternal ? "Đã thêm ghi chú nội bộ." : "Đã thêm phản hồi hỗ trợ.",
                OccurredAt = note.CreatedAt
            });
        }

        if (request.ResolvedAt.HasValue)
        {
            timeline.Add(new ManagerCustomerSupportTimelineItemResponse
            {
                EventType = "request_resolved",
                Description = "Yêu cầu hỗ trợ đã được đánh dấu hoàn tất.",
                OccurredAt = request.ResolvedAt.Value
            });
        }

        if (request.ClosedAt.HasValue)
        {
            timeline.Add(new ManagerCustomerSupportTimelineItemResponse
            {
                EventType = "request_closed",
                Description = "Yêu cầu hỗ trợ đã được đóng.",
                OccurredAt = request.ClosedAt.Value
            });
        }

        return timeline.OrderBy(item => item.OccurredAt).ToList();
    }

    private static ManagerCustomerSupportUserResponse MapUser(User user) => new()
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

    private static DateTime GetOverdueThresholdUtc() => DateTime.UtcNow.AddHours(-OverdueThresholdHours);
}
