using System.Net.Mail;
using System.Text.RegularExpressions;
using CareNest_API.DTOs.Admin;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class AdminInternalStaffService(
    IAdminInternalStaffRepository repository,
    IRefreshTokenRepository refreshTokenRepository,
    IAuditLogService auditLogService) : IAdminInternalStaffService
{
    private static readonly string[] InternalRoles = ["Manager", "Moderator", "CustomerSupport"];

    public async Task<AdminInternalStaffAccountListResponse> GetPagedAsync(AdminInternalStaffListQuery query)
    {
        query ??= new AdminInternalStaffListQuery();
        var role = NormalizeInternalRole(query.Role);
        if (!string.IsNullOrWhiteSpace(query.Role) && role == null)
            throw new ArgumentException("Role chỉ có thể là Manager, Moderator hoặc CustomerSupport.");
        if (query.Status.HasValue && query.Status.Value is not ((int)UserStatus.Active or (int)UserStatus.Inactive))
            throw new ArgumentException("Trạng thái lọc chỉ có thể là Active hoặc Inactive.");

        var page = Math.Max(query.Page, 1);
        var pageSize = Math.Clamp(query.PageSize, 1, 100);
        var (items, total) = await repository.GetPagedAsync(
            role,
            query.Status,
            query.Search,
            page,
            pageSize,
            InternalRoles);

        return new AdminInternalStaffAccountListResponse
        {
            Total = total,
            Page = page,
            PageSize = pageSize,
            Items = items.Select(Map).ToList()
        };
    }

    public async Task<AdminInternalStaffAccountResponse?> GetByIdAsync(Guid userId)
    {
        var user = await repository.GetByIdAsync(userId, InternalRoles);
        return user == null ? null : Map(user);
    }

    public async Task<(bool Success, int StatusCode, string Message, AdminInternalStaffAccountResponse? Data)> CreateAsync(
        Guid adminUserId,
        CreateInternalStaffAccountRequest? request)
    {
        var validationMessage = ValidateCreateRequest(request, out var role, out var email, out var phoneNumber);
        if (validationMessage != null)
            return (false, StatusCodes.Status400BadRequest, validationMessage, null);

        if (await repository.IsEmailInUseAsync(email!))
            return (false, StatusCodes.Status409Conflict, "Email đã được sử dụng.", null);
        if (phoneNumber != null && await repository.IsPhoneInUseAsync(phoneNumber))
            return (false, StatusCodes.Status409Conflict, "Số điện thoại đã được sử dụng.", null);

        var roleEntity = await repository.GetRoleByNameAsync(role!);
        if (roleEntity == null)
            return (false, StatusCodes.Status500InternalServerError, "Role nội bộ chưa được cấu hình trong hệ thống.", null);

        var nowUtc = DateTime.UtcNow;
        var user = new User
        {
            Id = Guid.NewGuid(),
            Email = email!,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(request!.Password),
            FirstName = request.FirstName.Trim(),
            LastName = request.LastName.Trim(),
            PhoneNumber = phoneNumber,
            Status = (int)UserStatus.Active,
            EmailConfirmed = true,
            PhoneConfirmed = false,
            AuthProvider = (int)AuthProvider.Email,
            CreatedAt = nowUtc,
            CreatedBy = adminUserId,
            IsDeleted = false
        };

        repository.AddUser(user);
        repository.AddUserRole(new UserRole
        {
            Id = Guid.NewGuid(),
            UserId = user.Id,
            RoleId = roleEntity.Id,
            CreatedAt = nowUtc,
            CreatedBy = adminUserId,
            IsDeleted = false
        });
        auditLogService.Record(
            adminUserId,
            AdminInternalStaffAuditActions.Created,
            "User",
            user.Id,
            newValue: new
            {
                user.Email,
                user.FirstName,
                user.LastName,
                user.PhoneNumber,
                role,
                user.Status
            });
        await repository.SaveChangesAsync();

        return (true, StatusCodes.Status201Created, "Đã tạo tài khoản nhân sự nội bộ.", await GetByIdAsync(user.Id));
    }

    public async Task<(bool Success, int StatusCode, string Message, AdminInternalStaffAccountResponse? Data)> UpdateAsync(
        Guid adminUserId,
        Guid targetUserId,
        UpdateInternalStaffAccountRequest? request)
    {
        var validationMessage = ValidateUpdateRequest(request, out var email, out var phoneNumber);
        if (validationMessage != null)
            return (false, StatusCodes.Status400BadRequest, validationMessage, null);

        var user = await repository.GetByIdAsync(targetUserId, InternalRoles);
        if (user == null)
            return (false, StatusCodes.Status404NotFound, "Không tìm thấy tài khoản nhân sự nội bộ.", null);

        if (await repository.IsEmailInUseAsync(email!, targetUserId))
            return (false, StatusCodes.Status409Conflict, "Email đã được sử dụng.", null);
        if (phoneNumber != null && await repository.IsPhoneInUseAsync(phoneNumber, targetUserId))
            return (false, StatusCodes.Status409Conflict, "Số điện thoại đã được sử dụng.", null);

        var oldValue = Snapshot(user);
        user.Email = email!;
        user.FirstName = request!.FirstName.Trim();
        user.LastName = request.LastName.Trim();
        user.PhoneNumber = phoneNumber;
        user.UpdatedAt = DateTime.UtcNow;
        user.UpdatedBy = adminUserId;

        auditLogService.Record(
            adminUserId,
            AdminInternalStaffAuditActions.Updated,
            "User",
            user.Id,
            oldValue,
            Snapshot(user));
        await repository.SaveChangesAsync();

        return (true, StatusCodes.Status200OK, "Đã cập nhật tài khoản nhân sự nội bộ.", Map(user));
    }

    public async Task<(bool Success, int StatusCode, string Message, AdminInternalStaffAccountResponse? Data)> UpdateStatusAsync(
        Guid adminUserId,
        Guid targetUserId,
        UpdateInternalStaffAccountStatusRequest? request)
    {
        if (request == null)
            return (false, StatusCodes.Status400BadRequest, "Dữ liệu cập nhật trạng thái là bắt buộc.", null);
        if (request.Status is not ((int)UserStatus.Active or (int)UserStatus.Inactive))
            return (false, StatusCodes.Status400BadRequest, "Chỉ có thể kích hoạt hoặc vô hiệu hóa tài khoản.", null);
        if (string.IsNullOrWhiteSpace(request.Reason) || request.Reason.Trim().Length > 500)
            return (false, StatusCodes.Status400BadRequest, "Lý do là bắt buộc và không được vượt quá 500 ký tự.", null);
        if (adminUserId == targetUserId)
            return (false, StatusCodes.Status400BadRequest, "Admin không thể thay đổi trạng thái tài khoản của chính mình.", null);

        var user = await repository.GetByIdAsync(targetUserId, InternalRoles);
        if (user == null)
            return (false, StatusCodes.Status404NotFound, "Không tìm thấy tài khoản nhân sự nội bộ.", null);
        if (user.Status == request.Status)
            return (false, StatusCodes.Status400BadRequest, "Tài khoản đang ở trạng thái được yêu cầu.", null);

        var oldValue = Snapshot(user);
        user.Status = request.Status;
        user.UpdatedAt = DateTime.UtcNow;
        user.UpdatedBy = adminUserId;

        if (request.Status == (int)UserStatus.Inactive)
            await refreshTokenRepository.RevokeAllForUserAsync(user.Id);

        auditLogService.Record(
            adminUserId,
            AdminInternalStaffAuditActions.StatusChanged,
            "User",
            user.Id,
            oldValue,
            new
            {
                user.Status,
                reason = request.Reason.Trim(),
                roles = GetInternalRoles(user)
            });
        await repository.SaveChangesAsync();

        var message = request.Status == (int)UserStatus.Active
            ? "Đã kích hoạt tài khoản nhân sự nội bộ."
            : "Đã vô hiệu hóa tài khoản và thu hồi các phiên đăng nhập.";
        return (true, StatusCodes.Status200OK, message, Map(user));
    }

    public async Task<(bool Success, int StatusCode, string Message, AdminInternalStaffAccountResponse? Data)> ChangeRoleAsync(
        Guid adminUserId,
        Guid targetUserId,
        ChangeInternalStaffRoleRequest? request)
    {
        if (request == null)
            return (false, StatusCodes.Status400BadRequest, "Dữ liệu đổi role là bắt buộc.", null);
        if (string.IsNullOrWhiteSpace(request.Reason) || request.Reason.Trim().Length > 500)
            return (false, StatusCodes.Status400BadRequest, "Lý do là bắt buộc và không được vượt quá 500 ký tự.", null);

        var newRoleName = NormalizeInternalRole(request.Role);
        if (newRoleName == null)
            return (false, StatusCodes.Status400BadRequest,
                "Role chỉ có thể là Manager, Moderator hoặc CustomerSupport.", null);

        var user = await repository.GetByIdAsync(targetUserId, InternalRoles);
        if (user == null)
            return (false, StatusCodes.Status404NotFound, "Không tìm thấy tài khoản nhân sự nội bộ.", null);

        var currentRoles = GetInternalRoles(user);
        if (currentRoles.Count == 1 && string.Equals(currentRoles[0], newRoleName, StringComparison.Ordinal))
            return (false, StatusCodes.Status400BadRequest, "Nhân sự đang có role được yêu cầu.", null);

        var newRole = await repository.GetRoleByNameAsync(newRoleName);
        if (newRole == null)
            return (false, StatusCodes.Status500InternalServerError, "Role nội bộ chưa được cấu hình trong hệ thống.", null);

        var nowUtc = DateTime.UtcNow;
        foreach (var userRole in user.UserRoles.Where(userRole =>
                     !userRole.IsDeleted &&
                     !userRole.Role.IsDeleted &&
                     InternalRoles.Contains(userRole.Role.Name)))
        {
            userRole.IsDeleted = true;
            userRole.UpdatedAt = nowUtc;
            userRole.UpdatedBy = adminUserId;
        }

        repository.AddUserRole(new UserRole
        {
            Id = Guid.NewGuid(),
            UserId = user.Id,
            RoleId = newRole.Id,
            CreatedAt = nowUtc,
            CreatedBy = adminUserId,
            IsDeleted = false
        });
        user.UpdatedAt = nowUtc;
        user.UpdatedBy = adminUserId;

        // Role claims are embedded in access tokens, so all sessions must be invalidated immediately.
        await refreshTokenRepository.RevokeAllForUserAsync(user.Id);
        auditLogService.Record(
            adminUserId,
            AdminInternalStaffAuditActions.RoleChanged,
            "User",
            user.Id,
            new { roles = currentRoles },
            new { role = newRoleName, reason = request.Reason.Trim() });
        await repository.SaveChangesAsync();

        return (true, StatusCodes.Status200OK,
            "Đã thay đổi role và thu hồi các phiên đăng nhập hiện tại.",
            await GetByIdAsync(user.Id));
    }

    private static string? ValidateCreateRequest(
        CreateInternalStaffAccountRequest? request,
        out string? role,
        out string? email,
        out string? phoneNumber)
    {
        role = null;
        email = null;
        phoneNumber = null;
        if (request == null)
            return "Dữ liệu tạo tài khoản là bắt buộc.";

        var validationMessage = ValidateCommonFields(
            request.Email,
            request.FirstName,
            request.LastName,
            request.PhoneNumber,
            out email,
            out phoneNumber);
        if (validationMessage != null)
            return validationMessage;
        if (string.IsNullOrWhiteSpace(request.Password) || !IsStrongPassword(request.Password))
            return "Mật khẩu phải có ít nhất 8 ký tự, gồm chữ in hoa và ký tự đặc biệt.";

        role = NormalizeInternalRole(request.Role);
        return role == null
            ? "Role chỉ có thể là Manager, Moderator hoặc CustomerSupport."
            : null;
    }

    private static string? ValidateUpdateRequest(
        UpdateInternalStaffAccountRequest? request,
        out string? email,
        out string? phoneNumber)
    {
        email = null;
        phoneNumber = null;
        return request == null
            ? "Dữ liệu cập nhật tài khoản là bắt buộc."
            : ValidateCommonFields(
                request.Email,
                request.FirstName,
                request.LastName,
                request.PhoneNumber,
                out email,
                out phoneNumber);
    }

    private static string? ValidateCommonFields(
        string? rawEmail,
        string? firstName,
        string? lastName,
        string? rawPhoneNumber,
        out string? email,
        out string? phoneNumber)
    {
        email = null;
        phoneNumber = string.IsNullOrWhiteSpace(rawPhoneNumber) ? null : rawPhoneNumber.Trim();
        if (string.IsNullOrWhiteSpace(rawEmail) || !IsValidEmail(rawEmail.Trim()))
            return "Email không hợp lệ.";
        if (string.IsNullOrWhiteSpace(firstName) || !IsValidName(firstName.Trim()))
            return "Họ chỉ được chứa chữ cái và khoảng trắng.";
        if (string.IsNullOrWhiteSpace(lastName) || !IsValidName(lastName.Trim()))
            return "Tên chỉ được chứa chữ cái và khoảng trắng.";
        if (phoneNumber != null && !IsValidPhone(phoneNumber))
            return "Số điện thoại phải gồm 10 đến 11 chữ số.";

        email = rawEmail.Trim().ToLowerInvariant();
        return null;
    }

    private static string? NormalizeInternalRole(string? role) =>
        string.IsNullOrWhiteSpace(role)
            ? null
            : InternalRoles.FirstOrDefault(item =>
                string.Equals(item, role.Trim(), StringComparison.OrdinalIgnoreCase));

    private static bool IsValidEmail(string email)
    {
        try
        {
            _ = new MailAddress(email);
            return true;
        }
        catch
        {
            return false;
        }
    }

    private static bool IsStrongPassword(string password) =>
        Regex.IsMatch(password, @"^(?=.*[A-Z])(?=.*[^A-Za-z0-9]).{8,}$");

    private static bool IsValidPhone(string phoneNumber) =>
        Regex.IsMatch(phoneNumber, @"^\d{10,11}$");

    private static bool IsValidName(string value) =>
        Regex.IsMatch(value, @"^[\p{L}\s]+$");

    private static object Snapshot(User user) => new
    {
        user.Email,
        user.FirstName,
        user.LastName,
        user.PhoneNumber,
        user.Status,
        roles = GetInternalRoles(user)
    };

    private static IReadOnlyList<string> GetInternalRoles(User user) =>
        user.UserRoles
            .Where(userRole =>
                !userRole.IsDeleted &&
                !userRole.Role.IsDeleted &&
                InternalRoles.Contains(userRole.Role.Name))
            .Select(userRole => userRole.Role.Name)
            .OrderBy(role => role)
            .ToList();

    private static AdminInternalStaffAccountResponse Map(User user) => new()
    {
        Id = user.Id,
        Email = user.Email,
        FirstName = user.FirstName,
        LastName = user.LastName,
        FullName = $"{user.FirstName} {user.LastName}".Trim(),
        PhoneNumber = user.PhoneNumber,
        Status = user.Status,
        StatusLabel = user.Status == (int)UserStatus.Active ? "Đang hoạt động" : "Đã vô hiệu hóa",
        EmailConfirmed = user.EmailConfirmed,
        CreatedAt = user.CreatedAt,
        CreatedBy = user.CreatedBy,
        UpdatedAt = user.UpdatedAt,
        UpdatedBy = user.UpdatedBy,
        LastLoginAt = user.LastLoginAt,
        Roles = GetInternalRoles(user)
    };
}
