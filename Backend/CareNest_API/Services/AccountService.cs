using CareNest_API.DTOs.Account;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class AccountService(IAccountRepository repository, IAvatarUrlResolver avatarUrls) : IAccountService
{
    private static readonly string[] PublicRoles = [SystemRoles.Family, SystemRoles.Caregiver];
    private static readonly string[] InternalRoles = [SystemRoles.Moderator, SystemRoles.Manager];

    public async Task<AccountListResponse> ModeratorViewAccountListAsync(
        string? role, int? status, string? search, int page, int pageSize)
    {
        if (!string.IsNullOrWhiteSpace(role) &&
            !PublicRoles.Contains(role.Trim(), StringComparer.OrdinalIgnoreCase))
            throw new ArgumentException("Moderator chỉ có thể lọc Family hoặc Caregiver.");
        if (status.HasValue && !Enum.IsDefined(typeof(UserStatus), status.Value))
            throw new ArgumentException("Trạng thái lọc không hợp lệ.");
        var normalizedRole = string.IsNullOrWhiteSpace(role) ? null :
            PublicRoles.First(value => string.Equals(value, role.Trim(), StringComparison.OrdinalIgnoreCase));
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 100);
        var (users, total) = await repository.GetPagedAccountsAsync(
            normalizedRole, status, search, page, pageSize, InternalRoles, PublicRoles);
        return new AccountListResponse
        {
            Items = users.Select(Map).ToList(), TotalCount = total, Page = page, PageSize = pageSize
        };
    }

    public async Task<(bool Success, AccountDto? Data, string? Message)> ModeratorViewAccountDetailAsync(Guid id)
    {
        var user = await repository.GetAccountWithRolesAsync(id);
        if (user == null || user.IsDeleted || ActiveRoles(user).Count != 1 ||
            !PublicRoles.Contains(ActiveRoles(user)[0]))
            return (false, null, "Không tìm thấy tài khoản.");
        return (true, Map(user), null);
    }

    private AccountDto Map(User user) => new()
    {
        Id = user.Id,
        FirstName = user.FirstName,
        LastName = user.LastName,
        Email = user.Email,
        PhoneNumber = user.PhoneNumber,
        AvatarUrl = avatarUrls.Resolve(user.AvatarUrl),
        DateOfBirth = user.DateOfBirth,
        Gender = user.Gender,
        Address = user.Address,
        City = user.City,
        District = user.District,
        Ward = user.Ward,
        Status = user.Status,
        EmailConfirmed = user.EmailConfirmed,
        CreatedAt = user.CreatedAt,
        CreatedBy = user.CreatedBy,
        UpdatedAt = user.UpdatedAt,
        UpdatedBy = user.UpdatedBy,
        LastLoginAt = user.LastLoginAt,
        Roles = ActiveRoles(user)
    };

    private static List<string> ActiveRoles(User user) => user.UserRoles
        .Where(link => !link.IsDeleted && !link.Role.IsDeleted)
        .Select(link => link.Role.Name).Distinct().ToList();
}
