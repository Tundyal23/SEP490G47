using System.Security.Claims;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Caregiver")]
[Route("api/caregiver/care-requests")]
public sealed class CaregiverFavoriteCareRequestsController(
    ICaregiverFavoriteCareRequestService favoriteService) : ControllerBase
{
    [HttpGet("favorites")]
    public async Task<IActionResult> GetFavorites([FromQuery] int page = 1, [FromQuery] int pageSize = 12)
    {
        try
        {
            var data = await favoriteService.GetFavoritesAsync(GetCurrentUserId(), page, pageSize);
            return Ok(new { success = true, data });
        }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
    }

    [HttpPost("{careRequestId:guid}/favorite/toggle")]
    public async Task<IActionResult> Toggle(Guid careRequestId)
    {
        try
        {
            var data = await favoriteService.ToggleAsync(GetCurrentUserId(), careRequestId);
            return Ok(new
            {
                success = true,
                message = data.IsFavorite ? "Đã lưu yêu cầu chăm sóc." : "Đã bỏ lưu yêu cầu chăm sóc.",
                data
            });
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
