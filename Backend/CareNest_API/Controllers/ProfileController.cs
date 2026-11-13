using CareNest_API.DTOs.Profile;
using CareNest_API.Services.Interfaces;
using CareNest_API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;

namespace CareNest_API.Controllers;
[ApiController]
[Route("api/[controller]")]
[Authorize]
public class ProfileController : ControllerBase
{
    private readonly IProfileService _profileService;
    public ProfileController(IProfileService profileService)
    {
        _profileService = profileService;
    }

    [HttpGet]
    public async Task<IActionResult> GetPersonalProfile()
    {
        try
        {
            var userId = GetCurrentUserId();
            var profile = await _profileService.GetPersonalProfileAsync(userId);
            return Ok(new { success = true, data = profile });
        }
        catch (UnauthorizedAccessException)
        {
            return Unauthorized(Fail("Phiên đăng nhập không hợp lệ."));
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(Fail(ex.Message));
        }
    }

    [HttpGet("completeness")]
    public async Task<IActionResult> GetCompleteness()
    {
        try
        {
            var profile = await _profileService.GetPersonalProfileAsync(GetCurrentUserId());
            return Ok(new { success = true, data = ProfileCompletenessPolicy.Calculate(profile, DateOnly.FromDateTime(DateTime.UtcNow)) });
        }
        catch (UnauthorizedAccessException) { return Unauthorized(Fail("Phiên đăng nhập không hợp lệ.")); }
        catch (InvalidOperationException ex) { return BadRequest(Fail(ex.Message)); }
    }

    [AllowAnonymous]
    [HttpGet("public/{userId:guid}")]
    public async Task<IActionResult> GetPublicProfile(Guid userId)
    {
        try
        {
            var requesterUserId = TryGetCurrentUserId();
            var profile = await _profileService.GetPublicProfileAsync(requesterUserId, userId);
            return Ok(new { success = true, data = profile });
        }
        catch (UnauthorizedAccessException)
        {
            return Unauthorized(Fail("Phiên đăng nhập không hợp lệ."));
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(Fail(ex.Message));
        }
    }

    [HttpPut]
    public async Task<IActionResult> UpdatePersonalInfo([FromBody] UpdatePersonalInfoRequest request)
    {
        try
        {
            var userId = GetCurrentUserId();
            var profile = await _profileService.UpdatePersonalInfoAsync(userId, request);
            return Ok(new { success = true, message = "Cập nhật thông tin cá nhân thành công.", data = profile });
        }
        catch (UnauthorizedAccessException)
        {
            return Unauthorized(Fail("Phiên đăng nhập không hợp lệ."));
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(Fail(ex.Message));
        }
    }

    [HttpPost("upload-avatar")]
    public async Task<IActionResult> UploadAvatar(IFormFile file)
    {
        if (file == null || file.Length == 0)
            return BadRequest(Fail("Vui lòng chọn file ảnh."));

        try
        {
            var userId = GetCurrentUserId();
            var avatarUrl = await _profileService.UploadAvatarAsync(userId, file);
            return Ok(new { success = true, message = "Cập nhật ảnh đại diện thành công.", data = avatarUrl });
        }
        catch (UnauthorizedAccessException)
        {
            return Unauthorized(Fail("Phiên đăng nhập không hợp lệ."));
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(Fail(ex.Message));
        }
    }

    [HttpPost("certificates")]
    public async Task<IActionResult> AddCertificate([FromBody] CreateCaregiverCertificateRequest request)
    {
        try
        {
            var userId = GetCurrentUserId();
            await _profileService.AddCaregiverCertificateAsync(userId, request);
            return Ok(new { success = true, message = "Thêm chứng chỉ thành công." });
        }
        catch (UnauthorizedAccessException)
        {
            return Unauthorized(Fail("Phiên đăng nhập không hợp lệ."));
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(Fail(ex.Message));
        }
    }

    [HttpGet("elderly")]
    public async Task<IActionResult> GetElderProfiles()
    {
        try
        {
            var userId = GetCurrentUserId();
            var elderly = await _profileService.GetElderProfilesAsync(userId);
            return Ok(new { success = true, data = elderly });
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(Fail(ex.Message));
        }
    }

    [HttpPost("elderly")]
    public async Task<IActionResult> CreateElderProfile([FromBody] CreateElderProfileRequest request)
    {
        try
        {
            var userId = GetCurrentUserId();
            var elder = await _profileService.CreateElderProfileAsync(userId, request);
            return CreatedAtAction(nameof(GetElderProfiles), new { }, new { success = true, message = "Thêm người cao tuổi thành công.", data = elder });
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(Fail(ex.Message));
        }
    }

    [HttpPut("elderly/{elderId}")]
    public async Task<IActionResult> UpdateElderProfile(Guid elderId, [FromBody] UpdateElderProfileRequest request)
    {
        try
        {
            var userId = GetCurrentUserId();
            var elder = await _profileService.UpdateElderProfileAsync(userId, elderId, request);
            return Ok(new { success = true, message = "Cập nhật thông tin người cao tuổi thành công.", data = elder });
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(Fail(ex.Message));
        }
    }

    [HttpDelete("elderly/{elderId}")]
    public async Task<IActionResult> DeleteElderProfile(Guid elderId)
    {
        try
        {
            var userId = GetCurrentUserId();
            await _profileService.DeleteElderProfileAsync(userId, elderId);
            return Ok(new { success = true, message = "Xóa người cao tuổi thành công." });
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(Fail(ex.Message));
        }
    }

    private Guid GetCurrentUserId()
    {
        var sub = User.FindFirst(ClaimTypes.NameIdentifier)?.Value
               ?? User.FindFirst("sub")?.Value;

        if (string.IsNullOrWhiteSpace(sub) || !Guid.TryParse(sub, out var userId))
            throw new UnauthorizedAccessException("Token không hợp lệ.");

        return userId;
    }

    private Guid? TryGetCurrentUserId()
    {
        var sub = User.FindFirst(ClaimTypes.NameIdentifier)?.Value
               ?? User.FindFirst("sub")?.Value;

        if (string.IsNullOrWhiteSpace(sub) || !Guid.TryParse(sub, out var userId))
            return null;

        return userId;
    }

    private static object Fail(string message) => new { success = false, message };

}

