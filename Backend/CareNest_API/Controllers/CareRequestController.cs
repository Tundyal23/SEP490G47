using System.Security.Claims;
using CareNest_API.DTOs.CareRequest;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Family")]
[Route("api/care-requests")]
public sealed class CareRequestController : ControllerBase
{
    private readonly ICareRequestService _careRequestService;
    private readonly ICaregiverCareRequestDiscoveryService _discoveryService;

    public CareRequestController(
        ICareRequestService careRequestService,
        ICaregiverCareRequestDiscoveryService discoveryService)
    {
        _careRequestService = careRequestService;
        _discoveryService = discoveryService;
    }

    [AllowAnonymous]
    [HttpGet("public")]
    public async Task<IActionResult> GetPublic([FromQuery] CaregiverCareRequestDiscoveryQuery query)
    {
        if (!ModelState.IsValid)
            return ValidationProblem(ModelState);

        try
        {
            var data = await _discoveryService.GetPublicListAsync(query);
            return Ok(new { success = true, data });
        }
        catch (ArgumentException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    [HttpGet("my")]
    public async Task<IActionResult> GetMy()
    {
        try
        {
            var items = await _careRequestService.GetMyCareRequestsAsync(GetCurrentUserId());
            return Ok(new { success = true, total = items.Count, data = items });
        }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
    }

    [HttpGet("prefill")]
    public async Task<IActionResult> GetPrefill()
    {
        try { return Ok(new { success = true, data = await _careRequestService.GetPrefillAsync(GetCurrentUserId()) }); }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetDetail(Guid id)
    {
        try { return Ok(new { success = true, data = await _careRequestService.GetDetailAsync(GetCurrentUserId(), id) }); }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
    }

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateCareRequestRequest request)
    {
        if (!ModelState.IsValid) return ValidationProblem(ModelState);
        try
        {
            var id = await _careRequestService.CreateAsync(GetCurrentUserId(), request, HttpContext.RequestAborted);
            return Ok(new
            {
                success = true,
                message = "Tạo yêu cầu chăm sóc thành công. Yêu cầu đang chờ Moderator duyệt.",
                data = new { id }
            });
        }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
    }

    [HttpPut("{id:guid}")]
    public async Task<IActionResult> Update(Guid id, [FromBody] UpdateCareRequestRequest request)
    {
        if (!ModelState.IsValid) return ValidationProblem(ModelState);
        try
        {
            await _careRequestService.UpdateAsync(GetCurrentUserId(), id, request, HttpContext.RequestAborted);
            return Ok(new { success = true, message = "Cập nhật yêu cầu chăm sóc thành công. Yêu cầu đang chờ Moderator duyệt lại." });
        }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        try
        {
            await _careRequestService.DeleteAsync(GetCurrentUserId(), id);
            return Ok(new { success = true, message = "Đã xóa yêu cầu chăm sóc." });
        }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
    }

    [HttpPost("{id:guid}/toggle-visibility")]
    public async Task<IActionResult> ToggleVisibility(Guid id)
    {
        try
        {
            var isPublic = await _careRequestService.ToggleVisibilityAsync(GetCurrentUserId(), id);
            return Ok(new { success = true, message = isPublic ? "Yêu cầu chăm sóc đã được hiển thị." : "Yêu cầu chăm sóc đã được ẩn.", data = new { isPublic } });
        }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
        catch (UnauthorizedAccessException exception) { return Forbid(exception.Message); }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId)
            ? userId
            : throw new UnauthorizedAccessException("Token không hợp lệ.");
    }

    private ObjectResult Forbidden(string message) =>
        StatusCode(StatusCodes.Status403Forbidden, new { success = false, message });
}
