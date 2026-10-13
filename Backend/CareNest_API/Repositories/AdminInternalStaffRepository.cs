using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class AdminInternalStaffRepository(CareNestDbContext db) : IAdminInternalStaffRepository
{
    public async Task<(List<User> Items, int Total)> GetPagedAsync(
        string? role,
        int? status,
        string? search,
        int page,
        int pageSize,
        IReadOnlyCollection<string> internalRoles)
    {
        var users = BuildInternalStaffQuery(internalRoles);

        if (!string.IsNullOrWhiteSpace(role))
            users = users.Where(user => user.UserRoles.Any(userRole =>
                !userRole.IsDeleted &&
                !userRole.Role.IsDeleted &&
                userRole.Role.Name == role));
        if (status.HasValue)
            users = users.Where(user => user.Status == status.Value);
        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim();
            users = users.Where(user =>
                user.Email.Contains(term) ||
                user.FirstName.Contains(term) ||
                user.LastName.Contains(term) ||
                (user.PhoneNumber != null && user.PhoneNumber.Contains(term)));
        }

        var total = await users.CountAsync();
        var items = await users
            .OrderByDescending(user => user.CreatedAt)
            .ThenBy(user => user.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Include(user => user.UserRoles.Where(userRole => !userRole.IsDeleted))
                .ThenInclude(userRole => userRole.Role)
            .ToListAsync();

        return (items, total);
    }

    public Task<User?> GetByIdAsync(Guid userId, IReadOnlyCollection<string> internalRoles) =>
        BuildInternalStaffQuery(internalRoles)
            .Include(user => user.UserRoles.Where(userRole => !userRole.IsDeleted))
                .ThenInclude(userRole => userRole.Role)
            .FirstOrDefaultAsync(user => user.Id == userId);

    public Task<bool> IsEmailInUseAsync(string email, Guid? excludedUserId = null) =>
        db.Users.AnyAsync(user =>
            user.Email == email &&
            (!excludedUserId.HasValue || user.Id != excludedUserId.Value));

    public Task<bool> IsPhoneInUseAsync(string phoneNumber, Guid? excludedUserId = null) =>
        db.Users.AnyAsync(user =>
            user.PhoneNumber == phoneNumber &&
            (!excludedUserId.HasValue || user.Id != excludedUserId.Value));

    public Task<Role?> GetRoleByNameAsync(string roleName) =>
        db.Roles.FirstOrDefaultAsync(role => role.Name == roleName && !role.IsDeleted);

    public void AddUser(User user) => db.Users.Add(user);

    public void AddUserRole(UserRole userRole) => db.UserRoles.Add(userRole);

    public Task SaveChangesAsync() => db.SaveChangesAsync();

    private IQueryable<User> BuildInternalStaffQuery(IReadOnlyCollection<string> internalRoles) =>
        db.Users.Where(user =>
            !user.IsDeleted &&
            user.UserRoles.Any(userRole =>
                !userRole.IsDeleted &&
                !userRole.Role.IsDeleted &&
                internalRoles.Contains(userRole.Role.Name)));
}
