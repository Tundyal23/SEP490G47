using System.Data;
using System.Net.Mail;
using System.Text.Json;
using System.Text.RegularExpressions;
using CareNest_API.Data;
using CareNest_API.DTOs.Manager;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using CareNest_API.Validations;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Services;

public sealed class ManagerAccountService(
    CareNestDbContext db,
    IRefreshTokenRepository refreshTokens,
    IAuditLogService audit,
    PasswordValidator passwordValidator,
    SessionConnectionRegistry sessionConnections) : IManagerAccountService
{
    public async Task<ManagerAccountPage> GetPageAsync(ManagerAccountListQuery query)
    {
        var role = string.IsNullOrWhiteSpace(query.Role) ? null : SystemRoles.Normalize(query.Role)
            ?? throw new ArgumentException("Vai trò lọc không hợp lệ.");
        if (query.Status.HasValue && !Enum.IsDefined(typeof(UserStatus), query.Status.Value))
            throw new ArgumentException("Trạng thái lọc không hợp lệ.");
        var page = Math.Max(1, query.Page);
        var pageSize = Math.Clamp(query.PageSize, 1, 100);
        var users = db.Users.AsNoTracking();
        if (!query.IncludeDeleted)
            users = users.Where(user => !user.IsDeleted);
        if (role != null)
            users = users.Where(user => user.UserRoles.Any(link =>
                !link.IsDeleted && !link.Role.IsDeleted && link.Role.Name == role));
        if (query.Status.HasValue)
            users = users.Where(user => user.Status == query.Status.Value);
        if (!string.IsNullOrWhiteSpace(query.Search))
        {
            var term = query.Search.Trim();
            if (term.Length > 100) throw new ArgumentException("Từ khóa tìm kiếm quá dài.");
            users = users.Where(user => user.Email.Contains(term) || user.FirstName.Contains(term) ||
                user.LastName.Contains(term) || (user.PhoneNumber != null && user.PhoneNumber.Contains(term)));
        }

        var total = await users.CountAsync();
        var items = await users.OrderByDescending(user => user.CreatedAt).ThenBy(user => user.Id)
            .Skip((page - 1) * pageSize).Take(pageSize)
            .Include(user => user.UserRoles).ThenInclude(link => link.Role).ToListAsync();
        return new ManagerAccountPage
        {
            Items = items.Select(user => Map(user)).ToList(), TotalCount = total, Page = page, PageSize = pageSize
        };
    }

    public async Task<ManagerAccountResponse?> GetAsync(Guid userId)
    {
        var user = await FindAsync(userId);
        return user == null ? null : Map(user);
    }

    public async Task<ManagerAccountResponse> CreateAsync(Guid actorId, ManagerCreateAccountRequest request)
    {
        ValidateIdentity(request.Email, request.FirstName, request.LastName, request.PhoneNumber);
        var roleName = SystemRoles.Normalize(request.Role) ?? throw new ArgumentException("Vai trò không hợp lệ.");
        if (string.IsNullOrWhiteSpace(request.Password) ||
            !Regex.IsMatch(request.Password, @"^(?=.*[A-Z])(?=.*[^A-Za-z0-9]).{8,}$"))
            throw new ArgumentException("Mật khẩu cần ít nhất 8 ký tự, chữ hoa và ký tự đặc biệt.");
        var email = request.Email.Trim().ToLowerInvariant();
        var phone = NormalizePhone(request.PhoneNumber);
        if (await db.Users.AnyAsync(user => !user.IsDeleted && user.Email == email))
            throw new InvalidOperationException("Email đã được sử dụng.");
        if (phone != null && await db.Users.AnyAsync(user => !user.IsDeleted && user.PhoneNumber == phone))
            throw new InvalidOperationException("Số điện thoại đã được sử dụng.");
        var role = await FindRoleAsync(roleName);
        var now = DateTime.UtcNow;
        var user = new User
        {
            Id = Guid.NewGuid(), Email = email, PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.Password),
            FirstName = request.FirstName.Trim(), LastName = request.LastName.Trim(), PhoneNumber = phone,
            Status = (int)UserStatus.Pending, EmailConfirmed = false,
            AuthProvider = (int)AuthProvider.Email, CreatedAt = now, CreatedBy = actorId
        };
        var link = new UserRole
        {
            Id = Guid.NewGuid(), UserId = user.Id, RoleId = role.Id,
            Role = role, CreatedAt = now, CreatedBy = actorId
        };
        db.Users.Add(user);
        db.UserRoles.Add(link);
        audit.Record(actorId, "Manager.Account.Created", "User", user.Id,
            newValue: new { user.Email, role = roleName, user.Status });
        await db.SaveChangesAsync();
        return Map(user, roleName);
    }

    public async Task<ManagerAccountResponse> UpdateAsync(Guid actorId, Guid userId, ManagerUpdateAccountRequest request)
    {
        ValidateIdentity(request.Email, request.FirstName, request.LastName, request.PhoneNumber);
        var user = await FindAsync(userId) ?? throw new KeyNotFoundException("Không tìm thấy tài khoản.");
        if (user.IsDeleted) throw new InvalidOperationException("Không thể sửa tài khoản đã xóa.");
        var email = request.Email.Trim().ToLowerInvariant();
        var phone = NormalizePhone(request.PhoneNumber);
        if (await db.Users.AnyAsync(other => other.Id != userId && !other.IsDeleted && other.Email == email))
            throw new InvalidOperationException("Email đã được sử dụng.");
        if (phone != null && await db.Users.AnyAsync(other => other.Id != userId && !other.IsDeleted && other.PhoneNumber == phone))
            throw new InvalidOperationException("Số điện thoại đã được sử dụng.");
        var emailChanged = !string.Equals(user.Email, email, StringComparison.OrdinalIgnoreCase);
        if (emailChanged && user.Status is ((int)UserStatus.Banned or (int)UserStatus.Inactive))
            throw new InvalidOperationException("Không thể đổi email của tài khoản đang bị khóa hoặc vô hiệu hóa.");
        if (emailChanged) await EnsureManagerSurvivesAsync(user);
        var old = new { user.Email, user.FirstName, user.LastName, user.PhoneNumber, user.EmailConfirmed, user.Status };
        user.Email = email;
        user.FirstName = request.FirstName.Trim();
        user.LastName = request.LastName.Trim();
        user.PhoneNumber = phone;
        if (emailChanged)
        {
            user.EmailConfirmed = false;
            user.Status = (int)UserStatus.Pending;
            await refreshTokens.RevokeAllForUserAsync(userId);
        }
        user.UpdatedAt = DateTime.UtcNow;
        user.UpdatedBy = actorId;
        audit.Record(actorId, "Manager.Account.Updated", "User", userId, old,
            new { user.Email, user.FirstName, user.LastName, user.PhoneNumber, user.EmailConfirmed, user.Status });
        await db.SaveChangesAsync();
        return Map(user);
    }

    public async Task<ManagerAccountResponse> ChangeRoleAsync(Guid actorId, Guid userId, ManagerChangeRoleRequest request)
    {
        if (actorId == userId) throw new InvalidOperationException("Người quản trị không thể đổi vai trò của chính mình.");
        var roleName = SystemRoles.Normalize(request.Role) ?? throw new ArgumentException("Vai trò không hợp lệ.");
        ValidateReason(request.Reason);
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable);
        var user = await FindAsync(userId) ?? throw new KeyNotFoundException("Không tìm thấy tài khoản.");
        if (user.IsDeleted) throw new InvalidOperationException("Không thể đổi vai trò của tài khoản đã xóa.");
        var oldRoles = ActiveRoles(user);
        if (oldRoles.Count == 1 && oldRoles[0] == roleName)
            throw new InvalidOperationException("Tài khoản đã có vai trò này.");
        await EnsureManagerSurvivesAsync(user);
        await EnsureAdminSurvivesAsync(user);
        var role = await FindRoleAsync(roleName);
        var now = DateTime.UtcNow;
        foreach (var link in user.UserRoles.Where(link => !link.IsDeleted))
        {
            link.IsDeleted = true;
            link.UpdatedAt = now;
            link.UpdatedBy = actorId;
        }
        db.UserRoles.Add(new UserRole
        {
            Id = Guid.NewGuid(), UserId = userId, RoleId = role.Id,
            CreatedAt = now, CreatedBy = actorId
        });
        user.UpdatedAt = now;
        user.UpdatedBy = actorId;
        await refreshTokens.RevokeAllForUserAsync(userId);
        audit.Record(actorId, "Manager.Account.RoleChanged", "User", userId,
            new { roles = oldRoles }, new { role = roleName, reason = request.Reason.Trim() });
        await db.SaveChangesAsync();
        await tx.CommitAsync();
        return (await GetAsync(userId))!;
    }

    public async Task<ManagerAccountResponse> ChangeStatusAsync(
        Guid actorId, Guid userId, ManagerUpdateAccountStatusRequest request)
    {
        if (actorId == userId)
            throw new InvalidOperationException("Người quản trị không thể đổi trạng thái của chính mình.");
        if (request == null || request.Status is not ((int)UserStatus.Active or (int)UserStatus.Inactive))
            throw new ArgumentException("Chỉ có thể chọn Đang hoạt động hoặc Tạm ngừng.");
        ValidateReason(request.Reason);

        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable);
        var user = await FindAsync(userId) ?? throw new KeyNotFoundException("Không tìm thấy tài khoản.");
        if (user.IsDeleted)
            throw new InvalidOperationException("Cần khôi phục tài khoản đã xóa mềm trước khi đổi trạng thái.");
        if (user.Status == request.Status)
            throw new InvalidOperationException("Tài khoản đã ở trạng thái được yêu cầu.");
        if (user.Status == (int)UserStatus.Banned)
            throw new InvalidOperationException("Tài khoản bị cấm phải được xử lý qua luồng kiểm duyệt.");
        if (request.Status == (int)UserStatus.Inactive && user.Status == (int)UserStatus.Pending &&
            !user.EmailConfirmed && ActiveRoles(user).Any(SystemRoles.Public.Contains))
            throw new InvalidOperationException("Family/Caregiver đang chờ OTP không thể tạm ngừng; hãy dùng xóa mềm nếu cần.");

        var old = new { user.Status, user.EmailConfirmed };
        if (request.Status == (int)UserStatus.Active && !user.EmailConfirmed)
        {
            var roles = ActiveRoles(user);
            if (!AccountStatusPolicy.CanAdministrativelyConfirmEmail(roles))
                throw new InvalidOperationException("Family/Caregiver phải tự xác thực email trước khi kích hoạt.");
            user.EmailConfirmed = true;
        }
        if (request.Status == (int)UserStatus.Inactive)
        {
            await EnsureManagerSurvivesAsync(user);
            await EnsureAdminSurvivesAsync(user);
        }

        user.Status = request.Status;
        user.UpdatedAt = DateTime.UtcNow;
        user.UpdatedBy = actorId;
        await refreshTokens.RevokeAllForUserAsync(userId);
        audit.Record(actorId, "Manager.Account.StatusChanged", "User", userId,
            old, new { user.Status, user.EmailConfirmed, reason = request.Reason.Trim() });
        await db.SaveChangesAsync();
        await tx.CommitAsync();
        return Map(user);
    }

    public async Task ResetPasswordAsync(Guid actorId, Guid userId, ManagerResetPasswordRequest request)
    {
        if (request == null) throw new ArgumentException("Thiếu thông tin đặt lại mật khẩu.");
        ValidateReason(request.Reason);
        var (valid, errors) = passwordValidator.Validate(request.NewPassword);
        if (!valid) throw new ArgumentException(string.Join(" ", errors));

        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable);
        var user = await FindAsync(userId) ?? throw new KeyNotFoundException("Không tìm thấy tài khoản.");
        if (user.IsDeleted) throw new InvalidOperationException("Cần khôi phục tài khoản đã xóa trước khi đặt lại mật khẩu.");
        user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.NewPassword);
        user.FailedLoginCount = 0;
        user.LockedUntilUtc = null;
        user.UpdatedAt = DateTime.UtcNow;
        user.UpdatedBy = actorId;
        await refreshTokens.RevokeAllForUserAsync(userId);
        var isAdmin = await db.Users.AnyAsync(actor => actor.Id == actorId && !actor.IsDeleted &&
            actor.UserRoles.Any(link => !link.IsDeleted && !link.Role.IsDeleted && link.Role.Name == SystemRoles.Admin));
        audit.Record(actorId, isAdmin ? "Admin.Account.PasswordReset" : "Manager.Account.PasswordReset", "User", userId,
            newValue: new { reason = request.Reason.Trim(), credential = "password", sessionsRevoked = true });
        await db.SaveChangesAsync();
        await tx.CommitAsync();
        sessionConnections.Abort(sessionConnections.Capture(userId));
    }

    public async Task DeactivateAsync(Guid actorId, Guid userId)
    {
        if (actorId == userId) throw new InvalidOperationException("Người quản trị không thể vô hiệu hóa tài khoản của chính mình.");
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable);
        var user = await FindAsync(userId) ?? throw new KeyNotFoundException("Không tìm thấy tài khoản.");
        if (user.IsDeleted) throw new InvalidOperationException("Tài khoản đã bị xóa.");
        await EnsureManagerSurvivesAsync(user);
        await EnsureAdminSurvivesAsync(user);
        var old = new { user.IsDeleted, user.Status };
        user.IsDeleted = true;
        user.Status = (int)UserStatus.Inactive;
        user.UpdatedAt = DateTime.UtcNow;
        user.UpdatedBy = actorId;
        await refreshTokens.RevokeAllForUserAsync(userId);
        audit.Record(actorId, "Manager.Account.Deactivated", "User", userId, old,
            new { user.IsDeleted, user.Status });
        await db.SaveChangesAsync();
        await tx.CommitAsync();
    }

    public async Task<ManagerAccountResponse> RestoreAsync(Guid actorId, Guid userId)
    {
        var user = await FindAsync(userId) ?? throw new KeyNotFoundException("Không tìm thấy tài khoản.");
        if (!user.IsDeleted) throw new InvalidOperationException("Tài khoản chưa bị xóa.");
        if (ActiveRoles(user).Count == 0) throw new InvalidOperationException("Tài khoản không có vai trò đang hoạt động.");
        if (await db.Users.AnyAsync(other => other.Id != userId && !other.IsDeleted && other.Email == user.Email))
            throw new InvalidOperationException("Email đã được tài khoản khác sử dụng.");
        if (user.PhoneNumber != null && await db.Users.AnyAsync(other =>
            other.Id != userId && !other.IsDeleted && other.PhoneNumber == user.PhoneNumber))
            throw new InvalidOperationException("Số điện thoại đã được tài khoản khác sử dụng.");
        var previous = await db.AuditLogs.AsNoTracking()
            .Where(entry => entry.EntityType == "User" && entry.EntityId == userId &&
                entry.Action == "Manager.Account.Deactivated")
            .OrderByDescending(entry => entry.CreatedAt)
            .Select(entry => entry.OldValue)
            .FirstOrDefaultAsync();
        var restoredStatus = (int)UserStatus.Inactive;
        if (previous != null)
        {
            using var document = JsonDocument.Parse(previous);
            if (document.RootElement.TryGetProperty("status", out var status) &&
                status.TryGetInt32(out var value) && Enum.IsDefined(typeof(UserStatus), value))
                restoredStatus = value;
        }
        user.IsDeleted = false;
        user.Status = user.EmailConfirmed ? restoredStatus : (int)UserStatus.Pending;
        user.UpdatedAt = DateTime.UtcNow;
        user.UpdatedBy = actorId;
        audit.Record(actorId, "Manager.Account.Restored", "User", userId,
            new { isDeleted = true }, new { user.IsDeleted, user.Status });
        await db.SaveChangesAsync();
        return Map(user);
    }

    private Task<User?> FindAsync(Guid userId) => db.Users
        .Include(user => user.UserRoles).ThenInclude(link => link.Role)
        .FirstOrDefaultAsync(user => user.Id == userId);

    private async Task<Role> FindRoleAsync(string roleName) =>
        await db.Roles.FirstOrDefaultAsync(role => role.Name == roleName && !role.IsDeleted)
        ?? throw new InvalidOperationException("Vai trò chưa được cấu hình.");

    private async Task EnsureManagerSurvivesAsync(User user)
    {
        if (user.Status != (int)UserStatus.Active || user.IsDeleted || !ActiveRoles(user).Contains(SystemRoles.Manager))
            return;
        var count = await db.Users.CountAsync(candidate => !candidate.IsDeleted &&
            candidate.Status == (int)UserStatus.Active && candidate.UserRoles.Any(link =>
                !link.IsDeleted && !link.Role.IsDeleted && link.Role.Name == SystemRoles.Manager));
        if (count <= 1) throw new InvalidOperationException("Không thể bỏ Manager đang hoạt động cuối cùng.");
    }

    private async Task EnsureAdminSurvivesAsync(User user)
    {
        if (user.Status != (int)UserStatus.Active || user.IsDeleted || !ActiveRoles(user).Contains(SystemRoles.Admin))
            return;

        var count = await db.Users.CountAsync(candidate => !candidate.IsDeleted &&
            candidate.Status == (int)UserStatus.Active && candidate.UserRoles.Any(link =>
                !link.IsDeleted && !link.Role.IsDeleted && link.Role.Name == SystemRoles.Admin));
        if (count <= 1) throw new InvalidOperationException("Không thể thay đổi Admin đang hoạt động cuối cùng.");
    }

    private static List<string> ActiveRoles(User user) => user.UserRoles
        .Where(link => !link.IsDeleted && !link.Role.IsDeleted && SystemRoles.All.Contains(link.Role.Name))
        .Select(link => link.Role.Name).Distinct().OrderBy(name => name).ToList();

    private static ManagerAccountResponse Map(User user, string? newRole = null) => new()
    {
        Id = user.Id, Email = user.Email, FirstName = user.FirstName, LastName = user.LastName,
        PhoneNumber = user.PhoneNumber, Status = user.Status, EmailConfirmed = user.EmailConfirmed,
        IsDeleted = user.IsDeleted, CreatedAt = user.CreatedAt, LastLoginAt = user.LastLoginAt,
        Roles = newRole == null ? ActiveRoles(user) : [newRole]
    };

    private static void ValidateIdentity(string? email, string? firstName, string? lastName, string? phone)
    {
        if (string.IsNullOrWhiteSpace(email) || email.Length > 256 ||
            !MailAddress.TryCreate(email.Trim(), out var address) || address.Address != email.Trim())
            throw new ArgumentException("Email không hợp lệ.");
        if (string.IsNullOrWhiteSpace(firstName) || firstName.Length > 100 ||
            !Regex.IsMatch(firstName.Trim(), @"^[\p{L}\s]+$"))
            throw new ArgumentException("Họ không hợp lệ.");
        if (string.IsNullOrWhiteSpace(lastName) || lastName.Length > 100 ||
            !Regex.IsMatch(lastName.Trim(), @"^[\p{L}\s]+$"))
            throw new ArgumentException("Tên không hợp lệ.");
        if (NormalizePhone(phone) is { } number && !Regex.IsMatch(number, @"^\d{10,11}$"))
            throw new ArgumentException("Số điện thoại không hợp lệ.");
    }

    private static string? NormalizePhone(string? phone) => string.IsNullOrWhiteSpace(phone) ? null : phone.Trim();

    private static void ValidateReason(string? reason)
    {
        if (string.IsNullOrWhiteSpace(reason) || reason.Trim().Length > 500)
            throw new ArgumentException("Lý do là bắt buộc và tối đa 500 ký tự.");
    }
}
