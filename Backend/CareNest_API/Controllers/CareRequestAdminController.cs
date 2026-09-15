using System.Security.Claims;
using CareNest_API.DTOs.CareRequest;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Moderator,Admin")]
[Route("api/care-requests")]
public class CareRequestAdminController : ControllerBase
{
    private readonly ICareRequestAdminService _service;

    public CareRequestAdminController(ICareRequestAdminService service) => _service = service;

    [HttpGet("moderator-view-care-list")]
    public async Task<IActionResult> GetList([FromQuery] int? status, [FromQuery] int? moderationStatus,
        [FromQuery] string? search, [FromQuery] int page = 1, [FromQuery] int pageSize = 10)
    {
        var result = await _service.GetListAsync(status, moderationStatus, search, page, pageSize);
        return Ok(new { success = true, data = new { items = result.Items, result.TotalCount, page, pageSize } });
    }

    [HttpGet("moderator-view-care-detail/{id:guid}")]
    public async Task<IActionResult> GetDetail(Guid id)
    {
        try { return Ok(new { success = true, data = await _service.GetDetailAsync(id) }); }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
    }

    [HttpPatch("moderator-review-care-request/{id:guid}")]
    public async Task<IActionResult> Review(Guid id, [FromBody] ModerateCareRequestRequest request)
    {
        if (!ModelState.IsValid) return ValidationProblem(ModelState);
        try
        {
            await _service.ReviewAsync(id, GetCurrentUserId(), request);
            return Ok(new { success = true, message = "Xử lý yêu cầu chăm sóc thành công." });
        }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpPatch("moderator-deactivate-care-request/{id:guid}")]
    public async Task<IActionResult> Deactivate(Guid id)
    {
        try
        {
            await _service.DeactivateAsync(id, GetCurrentUserId());
            return Ok(new { success = true, message = "Đã vô hiệu hóa yêu cầu chăm sóc." });
        }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
    }

    [Authorize(Roles = "Admin")]
    [HttpPost("admin/backfill-coordinates")]
    public async Task<IActionResult> Backfill([FromBody] BackfillCareCoordinatesRequest? request)
    {
        if (!ModelState.IsValid) return ValidationProblem(ModelState);
        var result = await _service.BackfillCoordinatesAsync(
            request ?? new BackfillCareCoordinatesRequest(), GetCurrentUserId(), HttpContext.RequestAborted);
        return Ok(new { success = true, message = result.DryRun ? "Đã chạy dry-run backfill tọa độ." : "Đã backfill tọa độ.", data = result });
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId) ? userId : throw new UnauthorizedAccessException("Token không hợp lệ.");
    }
}
