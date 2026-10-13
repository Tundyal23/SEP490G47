using CareNest_API.Helpers;
using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface ICustomerSupportLoginAssistanceRepository
{
    Task<User?> GetCustomerWithRolesAsync(Guid customerUserId);
    Task<DateTime?> GetLatestOtpCreatedAtAsync(Guid customerUserId, OtpPurpose purpose);
    Task<bool> CustomerSupportRequestBelongsToCustomerAsync(Guid requestId, Guid customerUserId);
    Task SaveChangesAsync();
}
