using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IAdminInternalStaffRepository
{
    Task<(List<User> Items, int Total)> GetPagedAsync(
        string? role,
        int? status,
        string? search,
        int page,
        int pageSize,
        IReadOnlyCollection<string> internalRoles);

    Task<User?> GetByIdAsync(Guid userId, IReadOnlyCollection<string> internalRoles);
    Task<bool> IsEmailInUseAsync(string email, Guid? excludedUserId = null);
    Task<bool> IsPhoneInUseAsync(string phoneNumber, Guid? excludedUserId = null);
    Task<Role?> GetRoleByNameAsync(string roleName);
    void AddUser(User user);
    void AddUserRole(UserRole userRole);
    Task SaveChangesAsync();
}
