using CareNest_API.DTOs.CustomerSupport;

namespace CareNest_API.Services.Interfaces;

public interface ICustomerSupportNotificationService
{
    Task<CustomerSupportNotificationResponse> SendAsync(
        Guid supportUserId,
        SendCustomerSupportNotificationRequest request);
    Task<CustomerSupportNotificationListResponse> GetSentAsync(Guid supportUserId, int page, int pageSize);
    Task<CustomerSupportNotificationResponse?> GetSentDetailAsync(Guid supportUserId, Guid notificationId);
}
