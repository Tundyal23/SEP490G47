using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface ICustomerSupportWorkQueueRepository
{
    Task<CustomerSupportWorkQueueSummaryResponse> GetSummaryAsync(
        Guid supportUserId,
        DateTime overdueThresholdUtc);

    Task<IReadOnlyList<CustomerSupportRequest>> GetPriorityItemsAsync(
        Guid supportUserId,
        DateTime overdueThresholdUtc,
        int limit);
}
