using CareNest_API.DTOs.CustomerSupport;

namespace CareNest_API.Services.Interfaces;

public interface ICustomerSupportLoginAssistanceService
{
    Task<CustomerSupportLoginAssistanceResponse> GetLoginAssistanceAsync(Guid customerUserId, Guid supportUserId);
    Task<CustomerSupportOtpAssistanceResponse> ResendVerificationOtpAsync(
        Guid customerUserId,
        Guid supportUserId,
        CustomerSupportOtpAssistanceRequest request);
    Task<CustomerSupportOtpAssistanceResponse> SendPasswordResetOtpAsync(
        Guid customerUserId,
        Guid supportUserId,
        CustomerSupportOtpAssistanceRequest request);
}
