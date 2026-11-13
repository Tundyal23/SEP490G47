using System.Security.Claims;
using CareNest_API.DTOs.Finance;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Manager,FinanceStaff")]
[Route("api/finance/reports")]
public sealed class FinanceReportController(IFinanceReportService service) : ControllerBase
{
    [HttpGet("/api/finance/dashboard")]
    public async Task<IActionResult> GetDashboard([FromQuery] FinanceReportQuery query)
    {
        try
        {
            return Ok(new { success = true, data = await service.GetDashboardAsync(query) });
        }
        catch (ArgumentException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    [HttpGet("summary")]
    public async Task<IActionResult> GetSummary([FromQuery] FinanceReportQuery query)
    {
        try
        {
            return Ok(new { success = true, data = await service.GetSummaryAsync(query) });
        }
        catch (ArgumentException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    [HttpGet("/api/finance/transactions")]
    public async Task<IActionResult> GetTransactions([FromQuery] FinanceTransactionQuery query)
    {
        try
        {
            return Ok(new { success = true, data = await service.GetTransactionsAsync(query) });
        }
        catch (ArgumentException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    [HttpGet("transactions/export")]
    public async Task<IActionResult> ExportTransactions([FromQuery] FinanceReportQuery query)
    {
        try
        {
            var file = await service.ExportTransactionsAsync(GetCurrentUserId(), query);
            return File(file.Content, file.ContentType, file.FileName);
        }
        catch (ArgumentException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId) ? userId : throw new UnauthorizedAccessException("Không xác định được người dùng hiện tại.");
    }
}
