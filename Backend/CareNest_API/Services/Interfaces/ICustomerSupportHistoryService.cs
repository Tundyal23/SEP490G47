using CareNest_API.DTOs.CustomerSupport;

namespace CareNest_API.Services.Interfaces;

public interface ICustomerSupportHistoryService
{
    Task<CustomerSupportHistoryResponse> GetHistoryAsync(Guid customerUserId, CustomerSupportHistoryQuery query);
}
