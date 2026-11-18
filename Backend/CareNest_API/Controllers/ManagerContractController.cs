using CareNest_API.DTOs.Contract;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Manager")]
[Route("api/manager/contracts")]
public sealed class ManagerContractController(IManagerContractService service) : ControllerBase
{
    [HttpGet("overview")]
    public async Task<IActionResult> Overview() => Ok(new { success = true, data = await service.GetOverviewAsync() });

    [HttpGet]
    public async Task<IActionResult> List([FromQuery] ManagerContractListQuery query)
    {
        try { return Ok(new { success = true, data = await service.GetContractsAsync(query) }); }
        catch (ArgumentException error) { return BadRequest(new { success = false, message = error.Message }); }
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> Detail(Guid id)
    {
        var item = await service.GetContractDetailAsync(id);
        return item == null ? NotFound(new { success = false, message = "Không tìm thấy hợp đồng." })
            : Ok(new { success = true, data = item });
    }
}
