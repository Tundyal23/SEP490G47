using System.Security.Claims;
using CareNest_API.DTOs.Communication;
using CareNest_API.Hubs;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.AspNetCore.SignalR;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize]
[Route("api/communication")]
public class CommunicationController : ControllerBase
{
    private readonly ICommunicationService _service;
    private readonly IHubContext<ChatHub> _hubContext;

    public CommunicationController(ICommunicationService service, IHubContext<ChatHub> hubContext)
    {
        _service = service;
        _hubContext = hubContext;
    }

    [HttpGet("conversations")]
    public async Task<IActionResult> GetConversations()
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized(Fail("Không xác định được người dùng."));
        return Ok(new { success = true, data = await _service.GetConversationsAsync(userId.Value) });
    }

    [HttpGet("unread-count")]
    public async Task<IActionResult> GetUnreadCount()
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized(Fail("Không xác định được người dùng."));
        var unreadCount = await _service.GetTotalUnreadMessageCountAsync(userId.Value);
        return Ok(new { success = true, data = new { unreadCount } });
    }

    [HttpPost("conversations/{id:guid}/mark-read")]
    public async Task<IActionResult> MarkConversationRead(Guid id)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized(Fail("Không xác định được người dùng."));
        try
        {
            var markedCount = await _service.MarkConversationReadAsync(id, userId.Value);
            await _hubContext.Clients.Group(id.ToString())
                .SendAsync("ConversationRead", new { conversationId = id, readBy = userId.Value, markedCount });
            return Ok(new { success = true, data = new { markedCount } });
        }
        catch (UnauthorizedAccessException) { return Forbid(); }
    }

    [HttpGet("conversations/{id:guid}/messages")]
    public async Task<IActionResult> GetMessages(Guid id, [FromQuery] int page = 1, [FromQuery] int pageSize = 30)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized(Fail("Không xác định được người dùng."));
        try
        {
            var data = await _service.GetMessageHistoryAsync(id, userId.Value, page, pageSize);
            return Ok(new { success = true, data });
        }
        catch (KeyNotFoundException ex) { return NotFound(Fail(ex.Message)); }
        catch (UnauthorizedAccessException) { return Forbid(); }
    }

    [HttpPost("conversations")]
    public async Task<IActionResult> GetOrCreateConversation([FromBody] GetOrCreateConversationDto dto)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized(Fail("Không xác định được người dùng."));
        try
        {
            var data = await _service.GetOrCreateConversationAsync(userId.Value, dto.OtherUserId);
            return Ok(new { success = true, data });
        }
        catch (InvalidOperationException ex) { return BadRequest(Fail(ex.Message)); }
    }

    [HttpPost("conversations/{id:guid}/messages")]
    [EnableRateLimiting("send-message")]
    public async Task<IActionResult> SendMessage(Guid id, [FromBody] SendMessageDto dto)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized(Fail("Không xác định được người dùng."));
        dto.ConversationId = id;
        try
        {
            var data = await _service.SendMessageAsync(dto, userId.Value);
            await _hubContext.Clients.Group(id.ToString()).SendAsync("ReceiveMessage", data);
            return Ok(new { success = true, data });
        }
        catch (UnauthorizedAccessException) { return Forbid(); }
        catch (InvalidOperationException ex) { return BadRequest(Fail(ex.Message)); }
        catch (ArgumentException ex) { return BadRequest(Fail(ex.Message)); }
    }

    [HttpDelete("messages/{id:guid}")]
    public async Task<IActionResult> DeleteMessage(Guid id)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized(Fail("Không xác định được người dùng."));
        try
        {
            var deleted = await _service.DeleteMessageAsync(id, userId.Value);
            await _hubContext.Clients.Group(deleted.ConversationId.ToString())
                .SendAsync("MessageDeleted", new { messageId = deleted.MessageId, conversationId = deleted.ConversationId });
            return Ok(new { success = true, message = "Tin nhắn đã được xóa." });
        }
        catch (KeyNotFoundException ex) { return NotFound(Fail(ex.Message)); }
        catch (UnauthorizedAccessException) { return Forbid(); }
    }

    [HttpPost("messages/{id:guid}/report")]
    public async Task<IActionResult> ReportMessage(Guid id, [FromBody] ReportMessageDto dto)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized(Fail("Không xác định được người dùng."));
        try
        {
            await _service.ReportMessageAsync(id, userId.Value, dto);
            return Ok(new { success = true, message = "Báo cáo đã được gửi. Chúng tôi sẽ kiểm tra trong thời gian sớm nhất." });
        }
        catch (KeyNotFoundException ex) { return NotFound(Fail(ex.Message)); }
        catch (InvalidOperationException ex) { return BadRequest(Fail(ex.Message)); }
        catch (ArgumentException ex) { return BadRequest(Fail(ex.Message)); }
    }

    [HttpPatch("conversations/{id:guid}/status")]
    public async Task<IActionResult> UpdateConversationStatus(Guid id, [FromBody] UpdateConversationStatusDto dto)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized(Fail("Không xác định được người dùng."));
        try
        {
            var status = await _service.UpdateConversationStatusAsync(id, userId.Value, dto);
            await _hubContext.Clients.Group(id.ToString()).SendAsync("ConversationStatusChanged", new
            {
                conversationId = id,
                action = dto.Action,
                isBlocked = status.IsBlocked,
                blockedByUserId = status.BlockedByUserId
            });
            return Ok(new
            {
                success = true,
                message = $"Đã thực hiện hành động '{dto.Action}' thành công.",
                data = new { isBlocked = status.IsBlocked, isHidden = status.IsHidden, blockedByUserId = status.BlockedByUserId }
            });
        }
        catch (UnauthorizedAccessException) { return Forbid(); }
        catch (InvalidOperationException ex) { return BadRequest(Fail(ex.Message)); }
        catch (ArgumentException ex) { return BadRequest(Fail(ex.Message)); }
    }

    private Guid? GetCurrentUserId()
    {
        var value = User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? User.FindFirst("sub")?.Value;
        return Guid.TryParse(value, out var userId) ? userId : null;
    }

    private static object Fail(string message) => new { success = false, message };
}
