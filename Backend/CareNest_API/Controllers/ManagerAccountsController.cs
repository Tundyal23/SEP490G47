using System.Security.Claims;
using CareNest_API.DTOs.Manager;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Manager,Admin")]
[Route("api/manager/accounts")]
[Route("api/admin/accounts")]
public sealed class ManagerAccountsController(IManagerAccountService service) : ControllerBase
{
    [HttpGet]
    public Task<IActionResult> List([FromQuery] ManagerAccountListQuery query) =>
        Execute(async () => Ok(new { success = true, data = await service.GetPageAsync(query) }));

    [HttpGet("{userId:guid}")]
    public Task<IActionResult> Detail(Guid userId) => Execute(async () =>
    {
        var account = await service.GetAsync(userId);
        return account == null ? NotFound(new { success = false, message = "Không tìm thấy tài khoản." })
            : Ok(new { success = true, data = account });
    });

    [HttpPost]
    public Task<IActionResult> Create([FromBody] ManagerCreateAccountRequest request) => Execute(async () =>
    {
        var account = await service.CreateAsync(ActorId(), request);
        return CreatedAtAction(nameof(Detail), new { userId = account.Id }, new { success = true, data = account });
    });

    [HttpPut("{userId:guid}")]
    public Task<IActionResult> Update(Guid userId, [FromBody] ManagerUpdateAccountRequest request) =>
        Execute(async () => Ok(new { success = true, data = await service.UpdateAsync(ActorId(), userId, request) }));

    [HttpPatch("{userId:guid}/role")]
    public Task<IActionResult> ChangeRole(Guid userId, [FromBody] ManagerChangeRoleRequest request) =>
        Execute(async () => Ok(new { success = true, data = await service.ChangeRoleAsync(ActorId(), userId, request) }));

    [HttpPatch("{userId:guid}/status")]
    public Task<IActionResult> ChangeStatus(Guid userId, [FromBody] ManagerUpdateAccountStatusRequest request) =>
        Execute(async () => Ok(new { success = true, data = await service.ChangeStatusAsync(ActorId(), userId, request) }));

    [HttpPatch("{userId:guid}/reset-password")]
    public Task<IActionResult> ResetPassword(Guid userId, [FromBody] ManagerResetPasswordRequest request) =>
        Execute(async () =>
        {
            await service.ResetPasswordAsync(ActorId(), userId, request);
            return Ok(new { success = true, message = "Đã đặt lại mật khẩu và thu hồi phiên đăng nhập." });
        });

    [HttpDelete("{userId:guid}")]
    public Task<IActionResult> Deactivate(Guid userId) => Execute(async () =>
    {
        await service.DeactivateAsync(ActorId(), userId);
        return NoContent();
    });

    [HttpPatch("{userId:guid}/restore")]
    public Task<IActionResult> Restore(Guid userId) =>
        Execute(async () => Ok(new { success = true, data = await service.RestoreAsync(ActorId(), userId) }));

    private Guid ActorId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var id) ? id : throw new UnauthorizedAccessException();
    }

    private async Task<IActionResult> Execute(Func<Task<IActionResult>> action)
    {
        try { return await action(); }
        catch (UnauthorizedAccessException) { return Unauthorized(); }
        catch (KeyNotFoundException exception)
        { return NotFound(new { success = false, message = exception.Message }); }
        catch (ArgumentException exception)
        { return BadRequest(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception)
        { return Conflict(new { success = false, message = exception.Message }); }
    }
}
