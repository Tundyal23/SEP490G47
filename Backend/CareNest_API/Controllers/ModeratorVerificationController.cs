using System.Security.Claims;
using CareNest_API.DTOs.Verification;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Moderator")]
[Route("api/moderation/verifications")]
public sealed class ModeratorVerificationController : ControllerBase
{
    private readonly IModeratorVerificationService _service;

    public ModeratorVerificationController(IModeratorVerificationService service) => _service = service;

    [HttpGet]
    public async Task<IActionResult> GetList(
        [FromQuery] int? status = null,
        [FromQuery] int? requestType = null,
        [FromQuery] string? search = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 10)
    {
        try
        {
            var result = await _service.GetListAsync(status, requestType, search, page, pageSize);
            return Ok(new { success = true, data = new { items = result.Items, result.TotalCount, page, pageSize } });
        }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpGet("{requestId:guid}")]
    public async Task<IActionResult> GetDetail(Guid requestId)
    {
        try { return Ok(new { success = true, data = await _service.GetDetailAsync(requestId) }); }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
    }

    [HttpPost("{requestId:guid}/approve")]
    public async Task<IActionResult> Approve(Guid requestId)
    {
        try
        {
            await _service.ApproveAsync(GetCurrentUserId(), requestId);
            return Ok(new { success = true, message = "Yêu cầu xác minh đã được duyệt." });
        }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpPost("{requestId:guid}/reject")]
    public async Task<IActionResult> Reject(Guid requestId, [FromBody] RejectVerificationRequest request)
    {
        try
        {
            await _service.RejectAsync(GetCurrentUserId(), requestId, request);
            return Ok(new { success = true, message = "Yêu cầu xác minh đã bị từ chối." });
        }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId) ? userId : throw new UnauthorizedAccessException("Token không hợp lệ.");
    }
}
