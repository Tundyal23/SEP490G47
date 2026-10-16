using System.Security.Claims;
using CareNest_API.DTOs.Manager;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Manager")]
[Route("api/manager/business-reports")]
public sealed class ManagerBusinessReportController : ControllerBase
{
    private readonly IManagerBusinessReportService _service;

    public ManagerBusinessReportController(IManagerBusinessReportService service) => _service = service;

    [HttpGet("{reportType}/export")]
    public async Task<IActionResult> Export(string reportType, [FromQuery] ManagerBusinessReportQuery query)
    {
        try
        {
            var file = await _service.ExportAsync(GetCurrentUserId(), reportType, query);
            return File(file.Content, file.ContentType, file.FileName);
        }
        catch (ArgumentException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    [HttpGet("summary")]
    public async Task<IActionResult> GetSummary([FromQuery] ManagerBusinessSummaryQuery query)
    {
        try
        {
            return Ok(new { success = true, data = await _service.GetSummaryAsync(query) });
        }
        catch (ArgumentException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId)
            ? userId
            : throw new UnauthorizedAccessException("Không xác định được người dùng hiện tại.");
    }
}
