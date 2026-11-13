using CareNest_API.DTOs.Profile;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;

namespace CareNest_API.Controllers;

[ApiController]
[Route("api/onboarding/family")]
[Authorize]
public class FamilyOnboardingController : ControllerBase
{
    private readonly IProfileService _profileService;

    public FamilyOnboardingController(IProfileService profileService)
    {
        _profileService = profileService;
    }

    [HttpPut("profile")]
    public async Task<IActionResult> UpdateFamilyProfile([FromBody] UpdateFamilyProfileRequest request)
    {
        try
        {
            await _profileService.UpdateFamilyOnboardingProfileAsync(GetCurrentUserId(), request);
            return Ok(new { success = true, message = "Cập nhật hồ sơ gia đình thành công." });
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(new { success = false, message = ex.Message });
        }
    }

    [HttpPost("elder")]
    public async Task<IActionResult> CreateElder([FromBody] FamilyOnboardingElderRequest request)
    {
        try
        {
            var elder = await _profileService.CreateElderProfileAsync(GetCurrentUserId(), new CreateElderProfileRequest
            {
                SpecialNeeds = request.SpecialNeeds,
                Notes = request.Notes,
                Characteristic = request.Characteristic,
                ElderCareLevel = request.ElderCareLevel.HasValue
                    ? (CareNest_API.Enums.ElderCareLevel)request.ElderCareLevel.Value
                    : null
            });
            return Ok(new { success = true, message = "Thêm hồ sơ người cao tuổi thành công.", data = elder });
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(new { success = false, message = ex.Message });
        }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        if (!Guid.TryParse(value, out var userId))
            throw new UnauthorizedAccessException("Token không hợp lệ.");
        return userId;
    }
}
