using CareNest_API.DTOs.Caregiver;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;

namespace CareNest_API.Controllers;

[ApiController]
[Route("api/caregivers")]
public class CaregiversController : ControllerBase
{
    private readonly ICaregiverService _caregiverService;
    private readonly IFamilyRepository _familyRepository;

    public CaregiversController(ICaregiverService caregiverService, IFamilyRepository familyRepository)
    {
        _caregiverService = caregiverService;
        _familyRepository = familyRepository;
    }

    [AllowAnonymous]
    [HttpGet]
    public async Task<IActionResult> GetList([FromQuery] CaregiverListRequest request)
    {
        var familyProfileId = await GetCurrentFamilyProfileIdAsync();
        var result = await _caregiverService.GetListAsync(request, familyProfileId);
        return Ok(new { success = true, data = result });
    }

    [AllowAnonymous]
    [HttpGet("{caregiverProfileId:guid}")]
    public async Task<IActionResult> GetDetail(Guid caregiverProfileId)
    {
        try
        {
            var familyProfileId = await GetCurrentFamilyProfileIdAsync();
            var result = await _caregiverService.GetDetailAsync(caregiverProfileId, familyProfileId);
            return Ok(new { success = true, data = result });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { success = false, message = ex.Message });
        }
    }

    [Authorize(Roles = "Family")]
    [HttpGet("favorites/me")]
    public async Task<IActionResult> GetFavorites([FromQuery] int page = 1, [FromQuery] int pageSize = 12)
    {
        var familyProfile = await GetRequiredFamilyProfileAsync();
        var result = await _caregiverService.GetFavoritesAsync(familyProfile.Id, page, pageSize);
        return Ok(new { success = true, data = result });
    }

    [Authorize(Roles = "Family")]
    [HttpPost("{caregiverProfileId:guid}/favorite/toggle")]
    public async Task<IActionResult> ToggleFavorite(Guid caregiverProfileId)
    {
        try
        {
            var userId = GetRequiredUserId();
            var familyProfile = await GetRequiredFamilyProfileAsync();
            var result = await _caregiverService.ToggleFavoriteAsync(familyProfile.Id, caregiverProfileId, userId);
            return Ok(new { success = true, data = new { result.IsFavorite } });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { success = false, message = ex.Message });
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
    }

    private async Task<Guid?> GetCurrentFamilyProfileIdAsync()
    {
        var userId = TryGetUserId();
        return userId.HasValue ? (await _familyRepository.FindByUserIdAsync(userId.Value))?.Id : null;
    }

    private async Task<Models.FamilyProfile> GetRequiredFamilyProfileAsync()
    {
        var userId = GetRequiredUserId();
        return await _familyRepository.FindByUserIdAsync(userId)
            ?? throw new UnauthorizedAccessException("Chức năng này chỉ dành cho Family đã hoàn tất hồ sơ.");
    }

    private Guid GetRequiredUserId() =>
        TryGetUserId() ?? throw new UnauthorizedAccessException("Token không hợp lệ.");

    private Guid? TryGetUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId) ? userId : null;
    }
}
