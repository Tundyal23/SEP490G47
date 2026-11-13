using CareNest_API.DTOs.Admin;

namespace CareNest_API.Services.Interfaces;

public interface IAdminSystemConfigurationService
{
    Task<IReadOnlyList<SystemConfigurationResponse>> GetAllAsync();
    Task<SystemConfigurationResponse?> GetByKeyAsync(string key);
    Task<(bool Success, int StatusCode, string Message, SystemConfigurationResponse? Data)> UpdateAsync(
        Guid adminUserId,
        string key,
        UpdateSystemConfigurationRequest? request);
    SystemConfigurationSecurityStatusResponse GetSecurityStatus();
}
