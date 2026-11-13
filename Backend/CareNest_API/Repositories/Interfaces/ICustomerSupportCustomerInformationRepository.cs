using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface ICustomerSupportCustomerInformationRepository
{
    Task<(List<User> Items, int Total)> SearchCustomersAsync(CustomerInformationSearchQuery query);
    Task<User?> GetCustomerWithProfileAsync(Guid customerUserId);
    Task<(int CareRequests, int Applications, int Contracts, int Notifications, int UnreadNotifications)> GetSummaryAsync(Guid customerUserId);
    Task<(List<CareRequest> Items, int Total)> GetCareRequestsAsync(Guid customerUserId, CustomerInformationPageQuery query);
    Task<(List<CareApplication> Items, int Total)> GetApplicationsAsync(Guid customerUserId, CustomerInformationPageQuery query);
    Task<(List<Contract> Items, int Total)> GetContractsAsync(Guid customerUserId, CustomerInformationPageQuery query);
    Task<(List<Notification> Items, int Total)> GetNotificationsAsync(Guid customerUserId, CustomerInformationPageQuery query);
    Task SaveChangesAsync();
}
