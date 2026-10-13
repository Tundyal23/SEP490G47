using CareNest_API.Helpers;
using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces
{
    public interface IOtpRepository
    {
        void Add(OtpCode otp);
        Task<OtpCode?> FindActiveAsync(string email, OtpPurpose purpose, int maxAttempts);
        Task MarkPreviousAsUsedAsync(string email, OtpPurpose purpose);
        Task CleanupExpiredAsync();
        Task SaveChangesAsync();
    }
}
