using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Route("api/account")]
[Authorize(Roles = "Moderator")]
public sealed class AccountController(IAccountService accounts) : ControllerBase
{
    [HttpGet("moderator-view-account-list")]
    public async Task<IActionResult> ModeratorViewAccountList(
        [FromQuery] string? role = null,
        [FromQuery] int? status = null,
        [FromQuery] string? search = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 10)
    {
        try
        {
            return Ok(new { success = true, data = await accounts.ModeratorViewAccountListAsync(role, status, search, page, pageSize) });
        }
        catch (ArgumentException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    [HttpGet("moderator-view-account-detail/{id:guid}")]
    public async Task<IActionResult> ModeratorViewAccountDetail(Guid id)
    {
        var result = await accounts.ModeratorViewAccountDetailAsync(id);
        return result.Success
            ? Ok(new { success = true, data = result.Data })
            : NotFound(new { success = false, message = result.Message });
    }
}
