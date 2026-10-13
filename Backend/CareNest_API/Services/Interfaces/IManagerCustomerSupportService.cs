using CareNest_API.DTOs.CustomerSupport;

namespace CareNest_API.Services.Interfaces;

public interface IManagerCustomerSupportService
{
    Task<ManagerCustomerSupportOverviewResponse> GetOverviewAsync();
    Task<ManagerCustomerSupportListResponse> GetRequestsAsync(ManagerCustomerSupportListQuery query);
    Task<ManagerCustomerSupportRequestDetailResponse?> GetRequestDetailAsync(Guid requestId);
    Task<IReadOnlyList<ManagerCustomerSupportStaffPerformanceResponse>> GetStaffPerformanceAsync();
}
