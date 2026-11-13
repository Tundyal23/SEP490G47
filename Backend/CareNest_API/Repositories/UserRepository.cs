using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories
{
    public class UserRepository : IUserRepository
    {
        private readonly CareNestDbContext _db;

        public UserRepository(CareNestDbContext db) => _db = db;

        public void Add(User user) => _db.Users.Add(user);

        public async Task<User?> FindByEmailAsync(string email) =>
            await _db.Users.FirstOrDefaultAsync(u => u.Email == email && !u.IsDeleted);

        public async Task<User?> FindByIdAsync(Guid id) =>
        await _db.Users.FirstOrDefaultAsync(u => u.Id == id && !u.IsDeleted);

        public async Task<T> WithCredentialLockAsync<T>(Guid userId, Func<User, Task<T>> action)
        {
            await using var transaction = await _db.Database.BeginTransactionAsync();
            try
            {
                var user = await _db.Users
                    .FromSqlInterpolated($"SELECT * FROM [dbo].[Users] WITH (UPDLOCK, HOLDLOCK) WHERE Id = {userId}")
                    .FirstOrDefaultAsync(u => !u.IsDeleted)
                    ?? throw new InvalidOperationException("Người dùng không tồn tại.");

                await _db.Entry(user).ReloadAsync();
                var result = await action(user);
                await _db.SaveChangesAsync();
                await transaction.CommitAsync();
                return result;
            }
            catch
            {
                try { await transaction.RollbackAsync(); }
                finally { _db.ChangeTracker.Clear(); }
                throw;
            }
        }

        public async Task<List<string>> GetRolesAsync(Guid userId) =>
            await _db.UserRoles
                .Where(ur => ur.UserId == userId && !ur.IsDeleted && !ur.Role.IsDeleted)
                .Include(ur => ur.Role)
                .Select(ur => ur.Role.Name)
                .ToListAsync();

        public async Task AssignRoleAsync(Guid userId, string roleName)
        {
            if (!CareNest_API.Helpers.SystemRoles.All.Contains(roleName, StringComparer.OrdinalIgnoreCase))
                throw new InvalidOperationException("Vai trò không hợp lệ.");
            var role = await _db.Roles.FirstOrDefaultAsync(r => r.Name == roleName && !r.IsDeleted);
            if (role == null)
                throw new InvalidOperationException("Vai trò chưa được cấu hình.");

            var nowUtc = DateTime.UtcNow;
            var activeRoles = await _db.UserRoles
                .Where(ur => ur.UserId == userId && !ur.IsDeleted)
                .ToListAsync();

            foreach (var activeRole in activeRoles.Where(ur => ur.RoleId != role.Id))
            {
                activeRole.IsDeleted = true;
                activeRole.UpdatedAt = nowUtc;
            }

            if (activeRoles.Any(ur => ur.RoleId == role.Id))
                return;

            var previousRole = await _db.UserRoles
                .Where(ur => ur.UserId == userId && ur.RoleId == role.Id)
                .OrderByDescending(ur => ur.UpdatedAt ?? ur.CreatedAt)
                .FirstOrDefaultAsync();
            if (previousRole != null)
            {
                previousRole.IsDeleted = false;
                previousRole.UpdatedAt = nowUtc;
                return;
            }

            _db.UserRoles.Add(new UserRole
            {
                Id = Guid.NewGuid(),
                UserId = userId,
                RoleId = role.Id,
                CreatedAt = nowUtc,
                IsDeleted = false
            });
        }

        public async Task<T> WithRoleSelectionLockAsync<T>(Guid userId, Func<User, Task<T>> action)
        {
            // Lock the account before reading roles; opposite-role submissions must serialize.
            await using var transaction = await _db.Database.BeginTransactionAsync();
            var user = await _db.Users
                .FromSqlInterpolated($"SELECT * FROM Users WITH (UPDLOCK, HOLDLOCK) WHERE Id = {userId}")
                .FirstOrDefaultAsync(u => !u.IsDeleted)
                ?? throw new InvalidOperationException("Người dùng không tồn tại.");
            var result = await action(user);
            var roles = await GetRolesAsync(userId);
            if (roles.Contains("Family") && !await _db.FamilyProfiles.AnyAsync(p => p.UserId == userId && !p.IsDeleted))
                _db.FamilyProfiles.Add(new FamilyProfile { Id = Guid.NewGuid(), UserId = userId, CreatedAt = DateTime.UtcNow, CreatedBy = userId });
            if (roles.Contains("Caregiver") && !await _db.CaregiverProfiles.AnyAsync(p => p.UserId == userId && !p.IsDeleted))
                _db.CaregiverProfiles.Add(new CaregiverProfile { Id = Guid.NewGuid(), UserId = userId, CreatedAt = DateTime.UtcNow, CreatedBy = userId });
            await _db.SaveChangesAsync();
            await transaction.CommitAsync();
            return result;
        }

        public async Task RemoveAllRolesAsync(Guid userId)
        {
            var roles = await _db.UserRoles.Where(ur => ur.UserId == userId).ToListAsync();
            _db.UserRoles.RemoveRange(roles);
        }

        public async Task saveChanges() => await _db.SaveChangesAsync();

        // ── Moderator / Admin account management ──────────────────────────────

        /// <summary>
        /// Paginated list of users, excluding given roles.
        /// Optionally filter by status, keyword (name/email), and a specific allowed role.
        /// </summary>
        public async Task<(List<User> Users, int TotalCount)> GetPagedUsersAsync(
            string? role,
            int? status,
            string? search,
            int page,
            int pageSize,
            string[] excludedRoles,
            string[] allowedRoles)
        {
            var query = _db.Users
                .Where(u => !u.IsDeleted)
                .Where(u => u.UserRoles.Any(ur => !ur.IsDeleted && !excludedRoles.Contains(ur.Role.Name)))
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

        /// <summary>
        /// Find a user by Id with their Roles eagerly loaded.
        /// </summary>
        public async Task<User?> GetUserWithRolesAsync(Guid id) =>
            await _db.Users
                .Include(u => u.UserRoles)
                .ThenInclude(ur => ur.Role)
                .FirstOrDefaultAsync(u => u.Id == id && !u.IsDeleted);

        /// <summary>
        /// Returns true if the user holds any of the supplied roles.
        /// </summary>
        public async Task<bool> HasRolesAsync(Guid userId, string[] roleNames) =>
            await _db.UserRoles
                .Where(ur => ur.UserId == userId && !ur.IsDeleted)
                .Select(ur => ur.Role.Name)
                .AnyAsync(n => roleNames.Contains(n));

        public async Task<List<Guid>> GetActiveUserIdsByRoleAsync(string roleName) =>
       await _db.Users
           .Where(u => !u.IsDeleted
               && u.Status == 1
               && u.UserRoles.Any(ur => !ur.IsDeleted && ur.Role.Name == roleName))
           .Select(u => u.Id)
           .ToListAsync();


        public async Task<List<Guid>> GetActiveUserIdsByRolesAsync(IEnumerable<string> roleNames)
        {
            var normalizedRoles = roleNames
                .Where(role => !string.IsNullOrWhiteSpace(role))
                .Select(role => role.Trim())
                .Distinct(StringComparer.OrdinalIgnoreCase)
                .ToList();

            if (normalizedRoles.Count == 0)
                return [];

            return await _db.Users
                .Where(u => !u.IsDeleted
                    && u.Status == 1
                    && u.UserRoles.Any(ur => !ur.IsDeleted && normalizedRoles.Contains(ur.Role.Name)))
                .Select(u => u.Id)
                .Distinct()
                .ToListAsync();
        }

        // ── Admin moderator management ─────────────────────────────────────────

        /// <summary>Paginated list of users who have a specific role.</summary>
        public async Task<List<string>> GetNotificationAssignableRolesAsync() =>
            await _db.Roles
                .Where(r => !r.IsDeleted && r.Name != "Admin")
                .OrderBy(r => r.Name)
                .Select(r => r.Name)
                .ToListAsync();

        /// <summary>Check whether an email is already registered.</summary>
        public async Task<bool> IsEmailInUseAsync(string email) =>
            await _db.Users.AnyAsync(u => u.Email == email && !u.IsDeleted);

        public async Task<bool> IsPhoneInUseAsync(string phoneNumber) =>
        await _db.Users.AnyAsync(u => u.PhoneNumber == phoneNumber && !u.IsDeleted);

        /// <summary>Fetch a Role entity by name.</summary>
        public async Task<Role?> GetRoleByNameAsync(string roleName) =>
            await _db.Roles.FirstOrDefaultAsync(r => r.Name == roleName && !r.IsDeleted);

        /// <summary>Find a user by Id who must hold a specific role.</summary>
        public async Task<User?> GetUserByIdAndRoleAsync(Guid id, string roleName) =>
            await _db.Users.FirstOrDefaultAsync(u => u.Id == id && !u.IsDeleted &&
                u.UserRoles.Any(ur => !ur.IsDeleted && ur.Role.Name == roleName));

        public void AddUserRole(UserRole userRole) => _db.UserRoles.Add(userRole);


        /// <summary>
        /// Hard-delete: remove UserRoles first (FK), then the User row itself.
        /// </summary>
        public async Task HardDeleteUserAsync(Guid userId)
        {
            var roles = await _db.UserRoles.Where(ur => ur.UserId == userId).ToListAsync();
            _db.UserRoles.RemoveRange(roles);

            var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == userId);
            if (user != null)
                _db.Users.Remove(user);
        }
        public async Task SaveChangesAsync() => await _db.SaveChangesAsync();

    }
}
