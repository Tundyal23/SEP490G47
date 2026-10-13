using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface ICustomerSupportRequestRepository
{
    Task<(List<CustomerSupportRequest> Items, int Total)> GetRequestsAsync(CustomerSupportRequestListQuery query, Guid supportUserId, DateTime overdueThresholdUtc);
    Task<CustomerSupportRequest?> GetRequestByIdAsync(Guid requestId);
    Task<CustomerSupportRequest?> GetRequestForUpdateAsync(Guid requestId);
    Task<User?> GetActiveUserWithRolesAsync(Guid userId);
    Task<bool> RelatedEntityExistsAsync(string relatedEntityType, Guid relatedEntityId);
    void AddRequest(CustomerSupportRequest request);
    void AddNote(CustomerSupportRequestNote note);
    Task SaveChangesAsync();
}
