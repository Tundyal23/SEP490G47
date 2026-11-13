using CareNest_API.DTOs.Admin;

namespace CareNest_API.Services.Interfaces;

public interface IAdminInternalStaffService
{
    Task<AdminInternalStaffAccountListResponse> GetPagedAsync(AdminInternalStaffListQuery query);
    Task<AdminInternalStaffAccountResponse?> GetByIdAsync(Guid userId);
    Task<(bool Success, int StatusCode, string Message, AdminInternalStaffAccountResponse? Data)> CreateAsync(
        Guid adminUserId,
        CreateInternalStaffAccountRequest? request);
    Task<(bool Success, int StatusCode, string Message, AdminInternalStaffAccountResponse? Data)> UpdateAsync(
        Guid adminUserId,
        Guid targetUserId,
        UpdateInternalStaffAccountRequest? request);
    Task<(bool Success, int StatusCode, string Message, AdminInternalStaffAccountResponse? Data)> UpdateStatusAsync(
        Guid adminUserId,
        Guid targetUserId,
        UpdateInternalStaffAccountStatusRequest? request);
    Task<(bool Success, int StatusCode, string Message, AdminInternalStaffAccountResponse? Data)> ChangeRoleAsync(
        Guid adminUserId,
        Guid targetUserId,
        ChangeInternalStaffRoleRequest? request);
}
