using CareNest_API.DTOs.Account;

namespace CareNest_API.Services.Interfaces
{
    public interface IUserService
    {
        Task<AccountListResponse> GetAccountsAsync(
        string? role,
        int? status,
        string? search,
        int page,
        int pageSize);

        Task<(bool Success, AccountDto? Data, string? Message)> GetAccountAsync(Guid id);
        Task<(bool Success, int StatusCode, string Message, object? Data)> UpdateStatusAsync(Guid id, UpdateAccountStatusRequest request);

        Task<AccountListResponse> GetModeratorsAsync(
        string? search, int? status, int page, int pageSize);

        Task<(bool Success, AccountDto? Data, string? Message)> GetModeratorAsync(Guid id);

        Task<(bool Success, int StatusCode, string Message, object? Data)> CreateModeratorAsync(
        CreateModeratorRequest request);
    }
}
