using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IManagerCustomerSupportRepository
{
    Task<ManagerCustomerSupportOverviewResponse> GetOverviewAsync(DateTime overdueThresholdUtc);
    Task<(List<CustomerSupportRequest> Items, int Total)> GetRequestsAsync(ManagerCustomerSupportListQuery query, DateTime overdueThresholdUtc);
    Task<CustomerSupportRequest?> GetRequestByIdAsync(Guid requestId);
    Task<IReadOnlyList<ManagerCustomerSupportStaffPerformanceResponse>> GetStaffPerformanceAsync(DateTime overdueThresholdUtc);
}
