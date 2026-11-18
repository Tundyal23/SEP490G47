using CareNest_API.DTOs.CareApplication;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Manager")]
[Route("api/manager/operations")]
public sealed class ManagerApplicationBookingController(IManagerApplicationBookingService service) : ControllerBase
{
    [HttpGet("overview")]
    public async Task<IActionResult> Overview() => Ok(new { success = true, data = await service.GetOverviewAsync() });

    [HttpGet("applications")]
    public async Task<IActionResult> Applications([FromQuery] ManagerApplicationListQuery query)
    {
        try { return Ok(new { success = true, data = await service.GetApplicationsAsync(query) }); }
        catch (ArgumentException error) { return BadRequest(new { success = false, message = error.Message }); }
    }

    [HttpGet("applications/{id:guid}")]
    public async Task<IActionResult> Application(Guid id)
    {
        var item = await service.GetApplicationDetailAsync(id);
        return item == null ? NotFound(new { success = false, message = "Không tìm thấy đơn ứng tuyển." })
            : Ok(new { success = true, data = item });
    }

    [HttpGet("bookings")]
    public async Task<IActionResult> Bookings([FromQuery] ManagerBookingListQuery query)
    {
        try { return Ok(new { success = true, data = await service.GetBookingsAsync(query) }); }
        catch (ArgumentException error) { return BadRequest(new { success = false, message = error.Message }); }
    }

    [HttpGet("bookings/{id:guid}")]
    public async Task<IActionResult> Booking(Guid id)
    {
        var item = await service.GetBookingDetailAsync(id);
        return item == null ? NotFound(new { success = false, message = "Không tìm thấy lịch chăm sóc." })
            : Ok(new { success = true, data = item });
    }
}
