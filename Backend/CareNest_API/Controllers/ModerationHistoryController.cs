using CareNest_API.DTOs.Moderation;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Moderator")]
[Route("api/moderation/history")]
public sealed class ModerationHistoryController(IModerationHistoryService service) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetList([FromQuery] ModerationHistoryQuery query)
    {
        try
        {
            var result = await service.GetListAsync(query);
            return Ok(new { success = true, data = result });
        }
        catch (InvalidOperationException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetDetail(Guid id)
    {
        try
        {
            return Ok(new { success = true, data = await service.GetDetailAsync(id) });
        }
        catch (KeyNotFoundException exception)
        {
            return NotFound(new { success = false, message = exception.Message });
        }
    }
}
