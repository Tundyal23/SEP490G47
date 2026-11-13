using CareNest_API.DTOs.CustomerSupport;

namespace CareNest_API.Services.Interfaces;

public interface ICustomerSupportCustomerInformationService
{
    Task<CustomerInformationLookupResponse> SearchCustomersAsync(CustomerInformationSearchQuery query);
    Task<CustomerInformationOverviewResponse> GetOverviewAsync(Guid customerUserId, Guid supportUserId);
    Task<CustomerInformationPageResponse<CustomerInformationCareRequestResponse>> GetCareRequestsAsync(Guid customerUserId, CustomerInformationPageQuery query);
    Task<CustomerInformationPageResponse<CustomerInformationApplicationResponse>> GetApplicationsAsync(Guid customerUserId, CustomerInformationPageQuery query);
    Task<CustomerInformationPageResponse<CustomerInformationContractResponse>> GetContractsAsync(Guid customerUserId, CustomerInformationPageQuery query);
    Task<CustomerInformationPageResponse<CustomerInformationNotificationResponse>> GetNotificationsAsync(Guid customerUserId, CustomerInformationPageQuery query);
}
