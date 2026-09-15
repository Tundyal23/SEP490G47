using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Route("api/Admin")]
[Authorize(Roles = "Admin")]
public sealed class AdminController : ControllerBase
{
    private readonly IExportService _exportService;

    public AdminController(IExportService exportService) => _exportService = exportService;

    [HttpGet("export-system-data")]
    public async Task<IActionResult> ExportSystemData()
    {
        var file = await _exportService.ExportSystemDataToExcelAsync();
        return File(file,
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            $"CareNest_SystemData_{DateTime.UtcNow:yyyyMMdd}.xlsx");
    }
}
