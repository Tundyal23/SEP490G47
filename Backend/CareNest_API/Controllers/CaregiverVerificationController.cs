using System.Security.Claims;
using CareNest_API.DTOs.Verification;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Caregiver")]
[Route("api/caregiver-verifications")]
public sealed class CaregiverVerificationController : ControllerBase
{
    private readonly ICaregiverVerificationService _service;

    public CaregiverVerificationController(ICaregiverVerificationService service) => _service = service;

    [HttpGet("me")]
    public async Task<IActionResult> GetMyRequests()
    {
        try { return Ok(new { success = true, data = await _service.GetMyRequestsAsync(GetCurrentUserId()) }); }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
    }

    [HttpPost("identity/draft")]
    public async Task<IActionResult> CreateIdentityDraft()
    {
        try
        {
            var result = await _service.CreateIdentityDraftAsync(GetCurrentUserId());
            return Ok(new { success = true, message = "Đã tạo yêu cầu xác minh danh tính.", data = result });
        }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpPost("certificate/draft")]
    public async Task<IActionResult> CreateCertificateDraft([FromBody] CreateCertificateVerificationRequest request)
    {
        try
        {
            var result = await _service.CreateCertificateDraftAsync(GetCurrentUserId(), request);
            return Ok(new { success = true, message = "Đã tạo yêu cầu xác minh chứng chỉ.", data = result });
        }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpPost("health-certificate/draft")]
    public async Task<IActionResult> CreateHealthCertificateDraft()
    {
        try
        {
            var result = await _service.CreateHealthCertificateDraftAsync(GetCurrentUserId());
            return Ok(new { success = true, message = "Đã tạo yêu cầu xác minh giấy khám sức khỏe.", data = result });
        }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpPost("{requestId:guid}/documents")]
    public async Task<IActionResult> UploadDocument(Guid requestId, [FromForm] UploadVerificationDocumentRequest request)
    {
        try
        {
            var result = await _service.UploadDocumentAsync(GetCurrentUserId(), requestId, request, HttpContext.RequestAborted);
            return Ok(new { success = true, message = "Đã tải tài liệu xác minh.", data = result });
        }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpPost("{requestId:guid}/submit")]
    public async Task<IActionResult> Submit(Guid requestId)
    {
        try
        {
            await _service.SubmitAsync(GetCurrentUserId(), requestId);
            return Ok(new { success = true, message = "Yêu cầu xác minh đã được gửi cho Moderator." });
        }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpDelete("{requestId:guid}/documents/{documentId:guid}")]
    public async Task<IActionResult> DeleteDocument(Guid requestId, Guid documentId)
    {
        try
        {
            await _service.DeleteDocumentAsync(GetCurrentUserId(), requestId, documentId);
            return Ok(new { success = true, message = "Đã xóa tài liệu xác minh." });
        }
        catch (UnauthorizedAccessException exception) { return Forbidden(exception.Message); }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId) ? userId : throw new UnauthorizedAccessException("Token không hợp lệ.");
    }

    private ObjectResult Forbidden(string message) =>
        StatusCode(StatusCodes.Status403Forbidden, new { success = false, message });
}
