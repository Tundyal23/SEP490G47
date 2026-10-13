using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CustomerSupportWorkQueueService(
    ICustomerSupportWorkQueueRepository repository) : ICustomerSupportWorkQueueService
{
    private const int OverdueThresholdHours = 48;

    public async Task<CustomerSupportWorkQueueResponse> GetAsync(Guid supportUserId, int limit)
    {
        limit = Math.Clamp(limit, 1, 20);
        var overdueThresholdUtc = DateTime.UtcNow.AddHours(-OverdueThresholdHours);
        var summary = await repository.GetSummaryAsync(supportUserId, overdueThresholdUtc);
        var priorityItems = await repository.GetPriorityItemsAsync(supportUserId, overdueThresholdUtc, limit);

        return new CustomerSupportWorkQueueResponse
        {
            GeneratedAt = DateTime.UtcNow,
            Summary = summary,
            PriorityItems = priorityItems
                .Select(request => MapItem(request, supportUserId, overdueThresholdUtc))
                .ToList()
        };
    }

    private static CustomerSupportWorkQueueItemResponse MapItem(
        CustomerSupportRequest request,
        Guid supportUserId,
        DateTime overdueThresholdUtc)
    {
        var (status, statusLabel) = request.Status switch
        {
            (int)CustomerSupportRequestStatus.Received => ("received", "Đã tiếp nhận"),
            (int)CustomerSupportRequestStatus.InProgress => ("in_progress", "Đang xử lý"),
            _ => ("unknown", "Không xác định")
        };

        return new CustomerSupportWorkQueueItemResponse
        {
            Id = request.Id,
            Category = request.Category,
            Subject = request.Subject,
            Status = status,
            StatusLabel = statusLabel,
            CreatedAt = request.CreatedAt,
            IsOverdue = request.CreatedAt <= overdueThresholdUtc,
            IsAssignedToMe = request.AssignedSupportUserId == supportUserId,
            IsUnassigned = request.AssignedSupportUserId == null,
            Requester = MapUser(request.RequesterUser),
            AssignedSupport = request.AssignedSupportUser == null ? null : MapUser(request.AssignedSupportUser)
        };
    }

    private static CustomerSupportUserResponse MapUser(User user) => new()
    {
        Id = user.Id,
        FullName = $"{user.FirstName} {user.LastName}".Trim(),
        Email = user.Email,
        PhoneNumber = user.PhoneNumber
    };
}
