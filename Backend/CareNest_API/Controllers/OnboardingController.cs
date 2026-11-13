using CareNest_API.DTOs.Profile;
using CareNest_API.Services.Interfaces;
using CareNest_API.Enums;
using CareNest_API.Helpers;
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

    [HttpGet("caregiver/options")]
    [Authorize(Roles = "Caregiver")]
    public IActionResult GetCaregiverOptions() => Ok(new
    {
        success = true,
        data = new
        {
            minimumRateVnd = RateValidationRules.MinimumRateVnd,
            maximumRateVnd = RateValidationRules.MaximumRateVnd,
            rateType = 0,
            rateUnitLabel = "VNĐ/tháng",
            minimumAge = 18,
            maximumExperience = 80,
            maximumTravelDistance = 1000,
            educationLevels = Enum.GetValues<EducationLevel>().Select(value => new { value = (int)value, label = EnumDisplayHelper.GetDisplayName(value) }),
            proficiencyLevels = Enum.GetValues<ProficiencyLevel>().Select(value => new { value = (int)value, label = EnumDisplayHelper.GetDisplayName(value) })
        }
    });

    [HttpPut("caregiver/profile")]
    public async Task<IActionResult> UpdateCaregiverProfile([FromBody] UpdateCaregiverProfileRequest request)
    {
        try
        {
            var userId = GetCurrentUserId();
            var profile = await _onboarding.UpdateCaregiverProfileAsync(userId, request);
            // EF navigation properties can contain cycles and account data.
            // Return only the profile fields belonging to this operation.
            return Ok(new
            {
                success = true,
                message = "Cập nhật hồ sơ caregiver thành công.",
                data = new
                {
                    profile.Id,
                    profile.Bio,
                    profile.YearsOfExperience,
                    profile.EducationLevel,
                    profile.ExpectedRateMin,
                    profile.ExpectedRateMax,
                    profile.MaxTravelDistance,
                    profile.RateType
                }
            });
        }
        catch (UnauthorizedAccessException) { return Forbid(); }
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
    public async Task<IActionResult> UpdateCaregiverSkills([FromBody] UpdateCaregiverSkillsRequest request)
    {
        try
        {
            var userId = GetCurrentUserId();
            await _onboarding.UpdateCaregiverSkillsAsync(userId, request);
            return Ok(new { success = true, message = "Cập nhật kỹ năng caregiver thành công." });
        }
        catch (UnauthorizedAccessException) { return Forbid(); }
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
    public async Task<IActionResult> UpdateCaregiverAvailability([FromBody] UpdateCaregiverAvailabilityRequest request)
    {
        try
        {
            var userId = GetCurrentUserId();
            await _onboarding.UpdateCaregiverAvailabilityAsync(userId, request);
            return Ok(new { success = true, message = "Cập nhật thời gian làm việc thành công." });
        }
        catch (UnauthorizedAccessException) { return Forbid(); }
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

