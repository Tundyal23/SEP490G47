using CareNest_API.DTOs.Admin;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Manager,Admin")]
[Route("api/manager/audit-logs")]
[Route("api/admin/audit-logs")]
public sealed class ManagerAuditLogController(IAdminAuditLogService service) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetList([FromQuery] AdminAuditLogQuery query)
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

    [HttpGet("filter-options")]
    public async Task<IActionResult> GetFilterOptions() =>
        Ok(new { success = true, data = await service.GetFilterOptionsAsync() });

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
