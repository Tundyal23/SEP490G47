using System.Security.Claims;
using CareNest_API.DTOs.Booking;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize]
[Route("api/bookings")]
public sealed class BookingsController(IBookingService service) : ControllerBase
{
    [HttpGet("family/approved-applications")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> GetApprovedApplications() =>
        Ok(new { success = true, data = await service.GetApprovedApplicationsAsync(GetCurrentUserId()) });

    [HttpPost]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> Create([FromBody] CreateBookingRequest request)
    {
        try
        {
            var result = await service.CreateAsync(GetCurrentUserId(), request);
            return CreatedAtAction(nameof(GetDetail), new { bookingId = result.Id }, new
            {
                success = true,
                message = "Đã tạo booking và Care Agreement chờ Caregiver xác nhận.",
                data = result
            });
        }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpPost("contact-requests/{contactRequestId:guid}/hire")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> CreateDirectHire(Guid contactRequestId, [FromBody] CreateDirectHireBookingRequest request)
    {
        try
        {
            var result = await service.CreateDirectHireAsync(GetCurrentUserId(), contactRequestId, request);
            return CreatedAtAction(nameof(GetDetail), new { bookingId = result.Id }, new
            {
                success = true,
                message = "Đã tạo lời mời thuê trực tiếp và Care Agreement chờ Caregiver xác nhận.",
                data = result
            });
        }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("family")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> GetFamilyBookings([FromQuery] BookingListQuery query)
    {
        try { return Ok(new { success = true, data = await service.GetForFamilyAsync(GetCurrentUserId(), query) }); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("caregiver")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> GetCaregiverBookings([FromQuery] BookingListQuery query)
    {
        try { return Ok(new { success = true, data = await service.GetForCaregiverAsync(GetCurrentUserId(), query) }); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("{bookingId:guid}")]
    [Authorize(Roles = "Family,Caregiver")]
    public async Task<IActionResult> GetDetail(Guid bookingId)
    {
        try { return Ok(new { success = true, data = await service.GetDetailAsync(GetCurrentUserId(), bookingId) }); }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
    }

    [HttpPut("{bookingId:guid}")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> Update(Guid bookingId, [FromBody] UpdateBookingRequest request)
    {
        try { return Ok(new { success = true, data = await service.UpdateAsync(GetCurrentUserId(), bookingId, request) }); }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpPost("{bookingId:guid}/respond")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> Respond(Guid bookingId, [FromBody] RespondBookingRequest request)
    {
        try { return Ok(new { success = true, data = await service.RespondAsync(GetCurrentUserId(), bookingId, request) }); }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("{bookingId:guid}/contract")]
    [Authorize(Roles = "Family,Caregiver")]
    public async Task<IActionResult> GetCareAgreement(Guid bookingId)
    {
        try { return Ok(new { success = true, data = await service.GetCareAgreementAsync(GetCurrentUserId(), bookingId) }); }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId) ? userId : throw new UnauthorizedAccessException("Token không hợp lệ.");
    }

    private static object Fail(string message) => new { success = false, message };
}
