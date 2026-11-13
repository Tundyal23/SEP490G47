using CareNest_API.DTOs.Account;

namespace CareNest_API.Services.Interfaces;

public interface IAccountService
{
    Task<AccountListResponse> ModeratorViewAccountListAsync(
        string? role, int? status, string? search, int page, int pageSize);

    Task<(bool Success, AccountDto? Data, string? Message)> ModeratorViewAccountDetailAsync(Guid id);
}
