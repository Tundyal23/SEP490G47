using CareNest_API.DTOs.Profile;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;

namespace CareNest_API.Controllers;
    [ApiController]
    [Route("api/[controller]")]
    [Authorize]
public class OnboardingController : ControllerBase
    {
    private readonly IOnboardingService _onboarding;
    private readonly ILogger<OnboardingController> _logger;

    public OnboardingController(IOnboardingService onboarding, ILogger<OnboardingController> logger)
    {
        _onboarding = onboarding;
        _logger = logger;
    }

    [HttpGet("status")]
    public async Task<IActionResult> GetStatus()
    {
        var userId = GetCurrentUserId();
        var status = await _onboarding.GetStatusAsync(userId);
        return Ok(new { success = true, data = status });
    }

    [HttpGet("skills")]
    public async Task<IActionResult> GetSkills()
    {
        var skills = await _onboarding.GetAllSkillsAsync();
        return Ok(new { success = true, data = skills });
    }

    [HttpPut("caregiver/profile")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> UpdateCaregiverProfile([FromBody] UpdateCaregiverProfileRequest request)
    {
        try
        {
            var userId = GetCurrentUserId();
            var profile = await _onboarding.UpdateCaregiverProfileAsync(userId, request);
            return Ok(new { success = true, message = "Cập nhật hồ sơ caregiver thành công.", data = profile });
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(new { success = false, message = ex.Message });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Unexpected error while updating caregiver profile.");
            return StatusCode(StatusCodes.Status500InternalServerError,
                new { success = false, message = "Lỗi máy chủ khi cập nhật hồ sơ caregiver. Vui lòng thử lại." });
        }
    }

    [HttpPut("caregiver/skills")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> UpdateCaregiverSkills([FromBody] UpdateCaregiverSkillsRequest request)
    {
        try
        {
            var userId = GetCurrentUserId();
            await _onboarding.UpdateCaregiverSkillsAsync(userId, request);
            return Ok(new { success = true, message = "Cập nhật kỹ năng caregiver thành công." });
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(new { success = false, message = ex.Message });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Unexpected error while updating caregiver skills.");
            return StatusCode(StatusCodes.Status500InternalServerError,
                new { success = false, message = "Lỗi máy chủ khi cập nhật kỹ năng caregiver. Vui lòng thử lại." });
        }
    }

    [HttpPut("caregiver/availability")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> UpdateCaregiverAvailability([FromBody] UpdateCaregiverAvailabilityRequest request)
    {
        try
        {
            var userId = GetCurrentUserId();
            await _onboarding.UpdateCaregiverAvailabilityAsync(userId, request);
            return Ok(new { success = true, message = "Cập nhật thời gian làm việc thành công." });
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(new { success = false, message = ex.Message });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Unexpected error while updating caregiver availability.");
            return StatusCode(StatusCodes.Status500InternalServerError,
                new { success = false, message = "Lỗi máy chủ khi cập nhật lịch làm việc. Vui lòng thử lại." });
        }
    }

    private Guid GetCurrentUserId()
    {
        var sub = User.FindFirst(ClaimTypes.NameIdentifier)?.Value
               ?? User.FindFirst("sub")?.Value;
        return Guid.Parse(sub!);
    }
}

