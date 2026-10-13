using CareNest_API.DTOs.Notification;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize]
[Route("api/notifications")]
public class NotificationController : ControllerBase
    {
        private readonly INotificationService _notificationService;

        public NotificationController(INotificationService notificationService)
        {
            _notificationService = notificationService;
        }

    [HttpGet("me")]
    public async Task<IActionResult> GetMyNotifications([FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        var userId = getCurrentUserId();
        if (!userId.HasValue)
            return Unauthorized(fail("Không xác định được người dùng hiện tại."));

        var notifications = await _notificationService.getMyNotifications(userId.Value, page, pageSize);
        return Ok(new
        {
            success = true,
            total = notifications.Total,
            unreadCount = notifications.UnreadCount,
            data = notifications.Items
        });
    }

    [HttpGet("unread-count")]
    public async Task<IActionResult> GetUnreadCount()
    {
        var userId = getCurrentUserId();
        if (!userId.HasValue)
            return Unauthorized(fail("Không xác định được người dùng hiện tại."));

        var unreadCount = await _notificationService.getUnreadCount(userId.Value);
        return Ok(new { success = true, data = new { unreadCount } });
    }

    [HttpPost("{id:guid}/mark-read")]
    public async Task<IActionResult> MarkRead(Guid id)
    {
        var userId = getCurrentUserId();
        if (!userId.HasValue)
            return Unauthorized(fail("Không xác định được người dùng hiện tại."));

        try
        {
            var notification = await _notificationService.markAsRead(userId.Value, id);
            return Ok(new { success = true, data = notification });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(fail(ex.Message));
        }
    }

    [HttpPost("mark-all-read")]
    public async Task<IActionResult> MarkAllRead()
    {
        var userId = getCurrentUserId();
        if (!userId.HasValue)
            return Unauthorized(fail("Không xác định được người dùng hiện tại."));

        var affected = await _notificationService.markAllAsRead(userId.Value);
        return Ok(new
        {
            success = true,
            message = affected == 0
                ? "Không có thông báo nào cần cập nhật."
                : $"Đã đánh dấu đã đọc {affected} thông báo.",
            data = new { affected }
        });
    }

    [HttpPost("/api/moderation/notifications")]
    [Authorize(Roles = "Moderator")]
    public async Task<IActionResult> ModeratorSendDirectNotification([FromBody] SendModeratorNotificationRequest request)
    {
        var moderatorUserId = getCurrentUserId();
        if (!moderatorUserId.HasValue)
            return Unauthorized(fail("Không xác định được Moderator hiện tại."));

        try
        {
            var result = await _notificationService.createModeratorDirectNotification(moderatorUserId.Value, request);
            return Ok(new { success = true, message = "Đã gửi thông báo đến người dùng.", data = result });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(fail(ex.Message));
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(fail(ex.Message));
        }
    }

    [HttpGet("/api/moderation/notifications")]
    [Authorize(Roles = "Moderator")]
    public async Task<IActionResult> ModeratorViewSentNotifications([FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        var moderatorUserId = getCurrentUserId();
        if (!moderatorUserId.HasValue)
            return Unauthorized(fail("Không xác định được Moderator hiện tại."));

        var result = await _notificationService.getModeratorDirectNotifications(moderatorUserId.Value, page, pageSize);
        return Ok(new { success = true, data = result });
    }

    [HttpGet("/api/moderation/notifications/{id:guid}")]
    [Authorize(Roles = "Moderator")]
    public async Task<IActionResult> ModeratorViewSentNotificationDetail(Guid id)
    {
        var moderatorUserId = getCurrentUserId();
        if (!moderatorUserId.HasValue)
            return Unauthorized(fail("Không xác định được Moderator hiện tại."));

        var result = await _notificationService.getModeratorDirectNotificationDetail(moderatorUserId.Value, id);
        return result == null
            ? NotFound(fail("Không tìm thấy thông báo đã gửi."))
            : Ok(new { success = true, data = result });
    }

    private Guid? getCurrentUserId()
    {
        var sub = User.FindFirst(ClaimTypes.NameIdentifier)?.Value
               ?? User.FindFirst("sub")?.Value;

        return Guid.TryParse(sub, out var userId) ? userId : null;
    }

    private static object fail(string message) => new { success = false, message };
}

