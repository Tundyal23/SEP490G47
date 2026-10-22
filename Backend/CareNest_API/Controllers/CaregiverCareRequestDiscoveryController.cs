using System.Security.Claims;
using CareNest_API.DTOs.CareRequest;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Family,Caregiver")]
[Route("api/caregiver/care-requests")]
[Route("api/care-requests/discover")]
public sealed class CaregiverCareRequestDiscoveryController(
    ICaregiverCareRequestDiscoveryService discoveryService) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetList([FromQuery] CaregiverCareRequestDiscoveryQuery query)
    {
        if (!ModelState.IsValid)
            return ValidationProblem(ModelState);

        try
        {
            var data = await discoveryService.GetListAsync(GetCurrentUserId(), query);
            return Ok(new { success = true, data });
        }
        catch (ArgumentException exception) { return BadRequest(new { success = false, message = exception.Message }); }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
    }

    [HttpGet("filter-options")]
    public async Task<IActionResult> GetFilterOptions()
    {
        var data = await discoveryService.GetFilterOptionsAsync();
        return Ok(new { success = true, data });
    }

    [HttpGet("{careRequestId:guid}")]
    public async Task<IActionResult> GetDetail(Guid careRequestId)
    {
        try
        {
            var data = await discoveryService.GetDetailAsync(GetCurrentUserId(), careRequestId);
            return Ok(new { success = true, data });
        }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId)
            ? userId
            : throw new UnauthorizedAccessException("Token không hợp lệ.");
    }

    private ObjectResult Forbidden(string message) =>
        StatusCode(StatusCodes.Status403Forbidden, new { success = false, message });
}
