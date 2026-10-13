using CareNest_API.DTOs.CustomerSupport;

namespace CareNest_API.Services.Interfaces;

public interface ICustomerSupportWorkQueueService
{
    Task<CustomerSupportWorkQueueResponse> GetAsync(Guid supportUserId, int limit);
}
