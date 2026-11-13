using CareNest_API.DTOs.Address;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[AllowAnonymous]
[Route("api/address")]
public class AddressController : ControllerBase
{
    private readonly ILocationService _locationService;

    public AddressController(ILocationService locationService) => _locationService = locationService;

    [HttpGet("location-tree")]
    public async Task<IActionResult> GetLocationTree(CancellationToken cancellationToken)
    {
        var data = await _locationService.GetLocationTreeAsync(cancellationToken);
        return data.Count == 0
            ? StatusCode(StatusCodes.Status503ServiceUnavailable, new { success = false, message = "Không thể tải danh sách tỉnh thành." })
            : Ok(new { success = true, data });
    }

    [HttpGet("suggest")]
    public async Task<ActionResult<IReadOnlyList<LocationApproxSuggestion>>> Suggest(
        [FromQuery] string? q, [FromQuery] int limit = 8, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(q) || q.Trim().Length < 2)
            return Ok(Array.Empty<LocationApproxSuggestion>());

        var data = await _locationService.SuggestApproximateAsync(q.Trim(), Math.Clamp(limit, 1, 10), cancellationToken);
        return Ok(data);
    }
}
