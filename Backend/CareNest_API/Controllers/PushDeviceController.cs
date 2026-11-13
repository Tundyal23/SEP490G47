using System.Security.Claims;
using CareNest_API.DTOs.PushNotifications;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize]
[Route("api/push-devices")]
public sealed class PushDeviceController : ControllerBase
{
    private readonly IPushDeviceService _pushDeviceService;

    public PushDeviceController(IPushDeviceService pushDeviceService)
    {
        _pushDeviceService = pushDeviceService;
    }

    [HttpPost]
    public async Task<IActionResult> Register([FromBody] RegisterPushDeviceRequest request, CancellationToken cancellationToken)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue)
            return Unauthorized(new { success = false, message = "Không xác định được người dùng hiện tại." });

        try
        {
            await _pushDeviceService.RegisterAsync(userId.Value, request, cancellationToken);
            return Ok(new { success = true, message = "Đã đăng ký thiết bị nhận thông báo." });
        }
        catch (InvalidOperationException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    [HttpDelete]
    public async Task<IActionResult> Unregister([FromBody] UnregisterPushDeviceRequest request, CancellationToken cancellationToken)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue)
            return Unauthorized(new { success = false, message = "Không xác định được người dùng hiện tại." });

        await _pushDeviceService.UnregisterAsync(userId.Value, request, cancellationToken);
        return Ok(new { success = true });
    }

    private Guid? GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId) ? userId : null;
    }
}
