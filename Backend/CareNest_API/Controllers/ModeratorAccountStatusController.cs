using System.Security.Claims;
using CareNest_API.DTOs.Moderation;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Moderator")]
[Route("api/moderator/accounts")]
public sealed class ModeratorAccountStatusController(IModeratorAccountStatusService service) : ControllerBase
{
    [HttpPatch("{userId:guid}/status")]
    public async Task<IActionResult> ChangeStatus(Guid userId, [FromBody] ModeratorAccountStatusRequest request)
    {
        var actorValue = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        if (!Guid.TryParse(actorValue, out var actorId)) return Unauthorized();
        try
        {
            var result = await service.ChangeStatusAsync(actorId, userId, request);
            return Ok(new { success = true, data = result });
        }
        catch (KeyNotFoundException exception)
        { return NotFound(new { success = false, message = exception.Message }); }
        catch (ArgumentException exception)
        { return BadRequest(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception)
        { return Conflict(new { success = false, message = exception.Message }); }
    }
}
