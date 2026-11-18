using System.Security.Claims;
using CareNest_API.DTOs.Report;
using CareNest_API.Helpers;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Manager")]
[Route("api/manager/reports")]
public sealed class ManagerReportController(IReportService reports) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> List([FromQuery] int? status = null, [FromQuery] string? entityType = null,
        [FromQuery] string? search = null, [FromQuery] int page = 1, [FromQuery] int pageSize = 10)
        => Ok(new { success = true, data = await reports.GetModeratorReportsAsync(
            status ?? ReportWorkflowStatus.Escalated, entityType, search, page, pageSize) });

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> Detail(Guid id)
    {
        var result = await reports.GetModeratorReportDetailAsync(id);
        return result.Success ? Ok(new { success = true, data = result.Data })
            : NotFound(new { success = false, message = result.Message });
    }

    [HttpPatch("{id:guid}/decision")]
    public async Task<IActionResult> Decide(Guid id, [FromBody] ManagerReportDecisionRequest request)
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        if (!Guid.TryParse(value, out var managerId)) return Unauthorized();
        var result = await reports.DecideReportAsync(id, managerId, request);
        return StatusCode(result.StatusCode, new { success = result.Success, message = result.Message, data = result.Data });
    }
}
