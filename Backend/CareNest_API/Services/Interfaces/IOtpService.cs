using CareNest_API.Helpers;
using CareNest_API.Models;

namespace CareNest_API.Services.Interfaces
{
    public interface IOtpService
    {
        Task<string> GenerateAsync(string email, OtpPurpose purpose, Guid? userId = null);
        Task<OtpCode?> ValidateAsync(string email, string code, OtpPurpose purpose);
    }
}
