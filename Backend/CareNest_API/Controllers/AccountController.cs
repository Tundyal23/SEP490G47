using CareNest_API.DTOs.Account;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Route("api/Account")]
[Authorize]
public sealed class AccountController : ControllerBase
{
    private readonly IAccountService _accountService;

    public AccountController(IAccountService accountService) => _accountService = accountService;

    [HttpGet("admin-view-moderator-account-list")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> AdminViewModeratorAccountList([FromQuery] string? search = null,
        [FromQuery] int? status = null, [FromQuery] int page = 1, [FromQuery] int pageSize = 10) =>
        Ok(new { success = true, data = await _accountService.AdminViewModeratorAccountListAsync(search, status, page, pageSize) });

    [HttpGet("admin-view-moderator-account-detail/{id:guid}")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> AdminViewModeratorAccountDetail(Guid id)
    {
        var result = await _accountService.AdminViewModeratorAccountDetailAsync(id);
        return result.Success ? Ok(new { success = true, data = result.Data }) : NotFound(new { success = false, message = result.Message });
    }

    [HttpPost("admin-create-moderator-account")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> AdminCreateModeratorAccount([FromBody] CreateModeratorRequest request)
    {
        var result = await _accountService.AdminCreateModeratorAccountAsync(request);
        return result.Success
            ? Ok(new { success = true, result.Message, data = result.Data })
            : StatusCode(result.StatusCode, new { success = false, message = result.Message });
    }

    [HttpPatch("admin-update-moderator-account/{id:guid}")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> AdminUpdateModeratorAccount(Guid id, [FromBody] UpdateAccountStatusRequest request)
    {
        var result = await _accountService.AdminUpdateModeratorAccountAsync(id, request);
        return result.Success ? Ok(new { success = true, result.Message }) : StatusCode(result.StatusCode, new { success = false, message = result.Message });
    }

    [HttpPatch("admin-toggle-moderator-account/{id:guid}")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> AdminToggleModeratorAccount(Guid id, [FromBody] UpdateAccountStatusRequest request)
    {
        var result = await _accountService.AdminToggleModeratorAccountAsync(id, request);
        return result.Success ? Ok(new { success = true, result.Message }) : StatusCode(result.StatusCode, new { success = false, message = result.Message });
    }

    [HttpGet("moderator-view-account-list")]
    [Authorize(Roles = "Moderator")]
    public async Task<IActionResult> ModeratorViewAccountList([FromQuery] string? role = null,
        [FromQuery] int? status = null, [FromQuery] string? search = null, [FromQuery] int page = 1, [FromQuery] int pageSize = 10) =>
        Ok(new { success = true, data = await _accountService.ModeratorViewAccountListAsync(role, status, search, page, pageSize) });

    [HttpGet("moderator-view-account-detail/{id:guid}")]
    [Authorize(Roles = "Moderator")]
    public async Task<IActionResult> ModeratorViewAccountDetail(Guid id)
    {
        var result = await _accountService.ModeratorViewAccountDetailAsync(id);
        return result.Success ? Ok(new { success = true, data = result.Data }) : NotFound(new { success = false, message = result.Message });
    }

    [HttpPatch("moderator-toggle-account-status/{id:guid}/status")]
    [Authorize(Roles = "Moderator")]
    public async Task<IActionResult> ModeratorToggleAccountStatus(Guid id, [FromBody] UpdateAccountStatusRequest request)
    {
        var result = await _accountService.ModeratorToggleAccountStatusAsync(id, request);
        return result.Success
            ? Ok(new { success = true, result.Message, data = result.Data })
            : StatusCode(result.StatusCode, new { success = false, message = result.Message });
    }
}
