using CareNest_API.DTOs.Manager;

namespace CareNest_API.Services.Interfaces;

public interface IManagerAccountService
{
    Task<ManagerAccountPage> GetPageAsync(ManagerAccountListQuery query);
    Task<ManagerAccountResponse?> GetAsync(Guid userId);
    Task<ManagerAccountResponse> CreateAsync(Guid actorId, ManagerCreateAccountRequest request);
    Task<ManagerAccountResponse> UpdateAsync(Guid actorId, Guid userId, ManagerUpdateAccountRequest request);
    Task<ManagerAccountResponse> ChangeRoleAsync(Guid actorId, Guid userId, ManagerChangeRoleRequest request);
    Task<ManagerAccountResponse> ChangeStatusAsync(Guid actorId, Guid userId, ManagerUpdateAccountStatusRequest request);
    Task ResetPasswordAsync(Guid actorId, Guid userId, ManagerResetPasswordRequest request);
    Task DeactivateAsync(Guid actorId, Guid userId);
    Task<ManagerAccountResponse> RestoreAsync(Guid actorId, Guid userId);
}
