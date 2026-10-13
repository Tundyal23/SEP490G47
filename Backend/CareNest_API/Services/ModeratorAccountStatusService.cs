using CareNest_API.Data;
using CareNest_API.DTOs.Moderation;
using CareNest_API.Helpers;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Services;

public sealed class ModeratorAccountStatusService(
    CareNestDbContext db,
    IRefreshTokenRepository refreshTokens,
    IAuditLogService audit,
    INotificationService notifications) : IModeratorAccountStatusService
{
    public async Task<ModeratorAccountStatusResponse> ChangeStatusAsync(
        Guid actorId, Guid userId, ModeratorAccountStatusRequest request)
    {
        if (request == null || request.Status is not ((int)UserStatus.Active or (int)UserStatus.Banned))
            throw new ArgumentException("Chỉ có thể khóa hoặc mở khóa tài khoản.");
        if (string.IsNullOrWhiteSpace(request.Reason) || request.Reason.Trim().Length > 500)
            throw new ArgumentException("Lý do là bắt buộc và tối đa 500 ký tự.");

        var user = await db.Users.Include(item => item.UserRoles).ThenInclude(link => link.Role)
            .FirstOrDefaultAsync(item => item.Id == userId && !item.IsDeleted)
            ?? throw new KeyNotFoundException("Không tìm thấy tài khoản.");
        var roles = user.UserRoles.Where(link => !link.IsDeleted && !link.Role.IsDeleted)
            .Select(link => link.Role.Name).Distinct().ToArray();
        if (roles.Length != 1 || !SystemRoles.Public.Contains(roles[0]))
            throw new InvalidOperationException("Moderator chỉ được xử lý tài khoản Family hoặc Caregiver.");
        if (request.Status == (int)UserStatus.Banned && user.Status != (int)UserStatus.Active ||
            request.Status == (int)UserStatus.Active && user.Status != (int)UserStatus.Banned)
            throw new InvalidOperationException("Chuyển trạng thái tài khoản không hợp lệ.");

        var previous = user.Status;
        user.Status = request.Status;
        user.UpdatedAt = DateTime.UtcNow;
        user.UpdatedBy = actorId;
        await refreshTokens.RevokeAllForUserAsync(userId);
        audit.Record(actorId, ModerationAuditActions.AccountStatusChanged, "User", userId,
            new { entityLabel = user.Email, status = previous, role = roles[0] },
            new { entityLabel = user.Email, status = user.Status, role = roles[0], reason = request.Reason.Trim() });
        await db.SaveChangesAsync();

        await notifications.createNotification(userId,
            request.Status == (int)UserStatus.Banned ? "Tài khoản đã bị khóa" : "Tài khoản đã được mở khóa",
            $"Trạng thái tài khoản đã thay đổi. Lý do: {request.Reason.Trim()}",
            NotificationTypes.AccountStatusChanged, userId, "User", actorId);

        return new ModeratorAccountStatusResponse
        {
            UserId = userId, PreviousStatus = previous,
            Status = user.Status, Reason = request.Reason.Trim()
        };
    }
}
