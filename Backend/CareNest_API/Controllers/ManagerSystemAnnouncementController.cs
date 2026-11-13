using System.Security.Claims;
using CareNest_API.DTOs.Admin;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Manager,Admin")]
[Route("api/manager/system-announcements")]
[Route("api/admin/system-announcements")]
public sealed class ManagerSystemAnnouncementController(IAdminSystemAnnouncementService service) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetList([FromQuery] SystemAnnouncementListQuery query)
    {
        try
        {
            return Ok(new { success = true, data = await service.GetListAsync(query) });
        }
        catch (InvalidOperationException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    [HttpGet("target-roles")]
    public async Task<IActionResult> GetTargetRoles() =>
        Ok(new { success = true, data = await service.GetTargetRolesAsync() });

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetDetail(Guid id)
    {
        var result = await service.GetDetailAsync(id);
        return result == null
            ? NotFound(new { success = false, message = "Không tìm thấy thông báo hệ thống." })
            : Ok(new { success = true, data = result });
    }

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateSystemAnnouncementRequest request)
    {
        var result = await service.CreateAsync(GetCurrentManagerUserId(), request);
        return result.Success
            ? StatusCode(result.StatusCode, new { success = true, message = result.Message, data = result.Data })
            : StatusCode(result.StatusCode, new { success = false, message = result.Message });
    }

    [HttpPut("{id:guid}")]
    public async Task<IActionResult> Update(Guid id, [FromBody] UpdateSystemAnnouncementRequest request)
    {
        var result = await service.UpdateAsync(GetCurrentManagerUserId(), id, request);
        return result.Success
            ? Ok(new { success = true, message = result.Message, data = result.Data })
            : StatusCode(result.StatusCode, new { success = false, message = result.Message });
    }

    [HttpPatch("{id:guid}/status")]
    public async Task<IActionResult> UpdateStatus(Guid id, [FromBody] UpdateSystemAnnouncementStatusRequest request)
    {
        var result = await service.UpdateStatusAsync(GetCurrentManagerUserId(), id, request);
        return result.Success
            ? Ok(new { success = true, message = result.Message })
            : StatusCode(result.StatusCode, new { success = false, message = result.Message });
    }

    private Guid GetCurrentManagerUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId) ? userId : Guid.Empty;
    }
}
