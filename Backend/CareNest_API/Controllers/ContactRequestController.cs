using System.Security.Claims;
using CareNest_API.DTOs.ContactRequest;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize]
[Route("api/contact-requests")]
public sealed class ContactRequestController(IContactRequestService service) : ControllerBase
{
    [HttpPost]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> Create([FromBody] CreateContactRequestRequest request)
    {
        try
        {
            var result = await service.CreateAsync(GetCurrentUserId(), request);
            return CreatedAtAction(nameof(GetDetail), new { contactRequestId = result.Id }, new
            {
                success = true,
                message = "Đã gửi yêu cầu liên hệ đến Caregiver.",
                data = result
            });
        }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("family")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> GetForFamily([FromQuery] ContactRequestListQuery query)
    {
        try { return Ok(new { success = true, data = await service.GetForFamilyAsync(GetCurrentUserId(), query) }); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("caregiver")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> GetForCaregiver([FromQuery] ContactRequestListQuery query)
    {
        try { return Ok(new { success = true, data = await service.GetForCaregiverAsync(GetCurrentUserId(), query) }); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("{contactRequestId:guid}")]
    [Authorize(Roles = "Family,Caregiver")]
    public async Task<IActionResult> GetDetail(Guid contactRequestId)
    {
        try
        {
            var isFamily = User.IsInRole("Family");
            return Ok(new { success = true, data = await service.GetDetailAsync(GetCurrentUserId(), isFamily, contactRequestId) });
        }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpPost("{contactRequestId:guid}/cancel")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> Cancel(Guid contactRequestId)
    {
        try
        {
            return Ok(new
            {
                success = true,
                message = "Đã hủy yêu cầu liên hệ.",
                data = await service.CancelAsync(GetCurrentUserId(), contactRequestId)
            });
        }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpPost("{contactRequestId:guid}/respond")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> Respond(Guid contactRequestId, [FromBody] RespondContactRequestRequest request)
    {
        try
        {
            var result = await service.RespondAsync(GetCurrentUserId(), contactRequestId, request);
            return Ok(new
            {
                success = true,
                message = result.Status == 1 ? "Đã chấp nhận yêu cầu liên hệ." : "Đã từ chối yêu cầu liên hệ.",
                data = result
            });
        }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId)
            ? userId
            : throw new UnauthorizedAccessException("Token không hợp lệ.");
    }

    private static object Fail(string message) => new { success = false, message };
}
