using CareNest_API.Data;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

    public class AccountRepository : IAccountRepository
    {
        private const string ModeratorRole = "Moderator";
        private readonly CareNestDbContext _db;

        public AccountRepository(CareNestDbContext db)
        {
            _db = db;
        }

        public async Task<(List<User> Users, int TotalCount)> GetPagedModeratorAccountsAsync(
        string? search,
        int? status,
        int page,
        int pageSize)
        {
            var query = _db.Users
                .Where(u => u.UserRoles.Any(ur => !ur.IsDeleted && ur.Role.Name == ModeratorRole))
                .AsQueryable();

            if (status.HasValue)
                query = query.Where(u => u.Status == status.Value);

            if (!string.IsNullOrWhiteSpace(search))
            {
                var s = search.Trim().ToLower();
                query = query.Where(u =>
                    u.Email.ToLower().Contains(s) ||
                    u.FirstName.ToLower().Contains(s) ||
                    u.LastName.ToLower().Contains(s));
            }

            var totalCount = await query.CountAsync();
            var users = await query
                .Include(u => u.UserRoles).ThenInclude(ur => ur.Role)
                .OrderByDescending(u => u.CreatedAt)
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .ToListAsync();

            return (users, totalCount);
        }

        public async Task<User?> GetModeratorAccountWithRolesAsync(Guid id) =>
       await _db.Users
           .Include(u => u.UserRoles)
           .ThenInclude(ur => ur.Role)
           .FirstOrDefaultAsync(u =>
               u.Id == id &&
               u.UserRoles.Any(ur => !ur.IsDeleted && ur.Role.Name == ModeratorRole));

        public async Task<bool> IsEmailInUseAsync(string email) =>
            await _db.Users.AnyAsync(u => u.Email == email);

        public async Task<Role?> GetRoleByNameAsync(string roleName) =>
           await _db.Roles.FirstOrDefaultAsync(r => r.Name == roleName && !r.IsDeleted);

        public void AddUser(User user) =>
            _db.Users.Add(user);

        public void AddUserRole(UserRole userRole) =>
        _db.UserRoles.Add(userRole);


        public async Task<(List<User> Users, int TotalCount)> GetPagedAccountsAsync(
       string? role,
       int? status,
       string? search,
       int page,
       int pageSize,
       string[] excludedRoles,
       string[] allowedRoles)
        {
            var query = _db.Users
                .Where(u => !u.IsDeleted &&
                    u.UserRoles.Any(ur => !ur.IsDeleted && !ur.Role.IsDeleted && allowedRoles.Contains(ur.Role.Name)) &&
                    !u.UserRoles.Any(ur => !ur.IsDeleted && !ur.Role.IsDeleted && !allowedRoles.Contains(ur.Role.Name)))
                .AsQueryable();

            if (status.HasValue)
                query = query.Where(u => u.Status == status.Value);

            if (!string.IsNullOrWhiteSpace(search))
            {
                var s = search.Trim().ToLower();
                query = query.Where(u =>
                    u.Email.ToLower().Contains(s) ||
                    u.FirstName.ToLower().Contains(s) ||
                    u.LastName.ToLower().Contains(s));
            }

            if (!string.IsNullOrWhiteSpace(role) && allowedRoles.Contains(role))
            {
                query = query.Where(u =>
                    u.UserRoles.Any(ur => !ur.IsDeleted && ur.Role.Name == role));
            }

            var totalCount = await query.CountAsync();
            var users = await query
                .OrderByDescending(u => u.CreatedAt)
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .Include(u => u.UserRoles)
                .ThenInclude(ur => ur.Role)
                .ToListAsync();

            return (users, totalCount);
        }

        public async Task<User?> GetAccountWithRolesAsync(Guid id) =>
    await _db.Users
        .Include(u => u.UserRoles)
        .ThenInclude(ur => ur.Role)
        .FirstOrDefaultAsync(u => u.Id == id);

        public async Task<(List<User> Users, int TotalCount)> GetPagedManagerAccountsAsync(
            string? role,
            int? status,
            string? search,
            int page,
            int pageSize)
        {
            var query = _db.Users
                .AsNoTracking()
                .Where(user => !user.IsDeleted);

            if (!string.IsNullOrWhiteSpace(role))
            {
                var normalizedRole = role.Trim();
                query = query.Where(user => user.UserRoles.Any(userRole =>
                    !userRole.IsDeleted &&
                    !userRole.Role.IsDeleted &&
                    userRole.Role.Name == normalizedRole));
            }

            if (status.HasValue)
                query = query.Where(user => user.Status == status.Value);

            if (!string.IsNullOrWhiteSpace(search))
            {
                var term = search.Trim().ToLower();
                query = query.Where(user =>
                    user.Email.ToLower().Contains(term) ||
                    user.FirstName.ToLower().Contains(term) ||
                    user.LastName.ToLower().Contains(term));
            }

            var totalCount = await query.CountAsync();
            var users = await query
                .OrderByDescending(user => user.CreatedAt)
                .ThenBy(user => user.Id)
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .Include(user => user.UserRoles)
                .ThenInclude(userRole => userRole.Role)
                .ToListAsync();

            return (users, totalCount);
        }

        public Task<User?> GetManagerAccountWithRolesAsync(Guid id) =>
            _db.Users
                .Include(user => user.UserRoles)
                .ThenInclude(userRole => userRole.Role)
                .FirstOrDefaultAsync(user => user.Id == id && !user.IsDeleted);

        public Task<int> CountActiveUsersByRoleAsync(string roleName) =>
            _db.Users.CountAsync(user =>
                !user.IsDeleted &&
                user.Status == (int)UserStatus.Active &&
                user.UserRoles.Any(userRole =>
                    !userRole.IsDeleted &&
                    !userRole.Role.IsDeleted &&
                    userRole.Role.Name == roleName));

        public async Task<User?> FindByIdAsync(Guid id) =>
            await _db.Users.FirstOrDefaultAsync(u => u.Id == id);

        public async Task SaveChangesAsync() =>
            await _db.SaveChangesAsync();
    }
