using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class DashboardController : ControllerBase
{
    private readonly IDashboardService _dashboardService;

    public DashboardController(IDashboardService dashboardService)
    {
        _dashboardService = dashboardService;
    }

    [Authorize(Roles = "Moderator")]
    [HttpGet("moderator/dashboard")]
    public async Task<IActionResult> ModeratorDashboard()
    {
        var stats = await _dashboardService.GetModeratorDashboardStatsAsync();
        return Ok(new { success = true, data = stats });
    }

    [Authorize(Roles = "Admin")]
    [HttpGet("admin/dashboard")]
    public async Task<IActionResult> AdminDashboard()
    {
        var stats = await _dashboardService.GetAdminDashboardStatsAsync();
        return Ok(new { success = true, data = stats });
    }

    [Authorize(Roles = "Manager")]
    [HttpGet("manager/dashboard")]
    public async Task<IActionResult> ManagerDashboard()
    {
        var stats = await _dashboardService.GetManagerDashboardStatsAsync();
        return Ok(new { success = true, data = stats });
    }
}

