using System.Security.Claims;
using CareNest_API.DTOs.Recommendation;
using CareNest_API.Helpers;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize]
[Route("api/recommendations")]
public sealed class RecommendationController(IRecommendationService recommendationService) : ControllerBase
{
    [HttpGet("caregivers-for-care-request/{careRequestId:guid}")]
    [Authorize(Roles = SystemRoles.Family)]
    public async Task<IActionResult> GetCaregiverRecommendations(
        Guid careRequestId,
        [FromQuery] RecommendationQuery query)
    {
        if (!ModelState.IsValid) return ValidationProblem(ModelState);
        try
        {
            var data = await recommendationService.GetCaregiverRecommendationsAsync(
                GetCurrentUserId(), careRequestId, query.TopK, HttpContext.RequestAborted);
            return Ok(new { success = true, data });
        }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpGet("care-requests-for-me")]
    [Authorize(Roles = SystemRoles.Caregiver)]
    public async Task<IActionResult> GetCareRequestRecommendations([FromQuery] RecommendationQuery query)
    {
        if (!ModelState.IsValid) return ValidationProblem(ModelState);
        try
        {
            var data = await recommendationService.GetCareRequestRecommendationsAsync(
                GetCurrentUserId(), query.TopK, HttpContext.RequestAborted);
            return Ok(new { success = true, data });
        }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
        catch (UnauthorizedAccessException exception) { return StatusCode(StatusCodes.Status403Forbidden, new { success = false, message = exception.Message }); }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId)
            ? userId
            : throw new UnauthorizedAccessException("Token không hợp lệ.");
    }
}
