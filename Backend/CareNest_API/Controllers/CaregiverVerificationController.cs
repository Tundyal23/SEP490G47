using System.Security.Claims;
using CareNest_API.Helpers;
using CareNest_API.DTOs.Verification;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = SystemRoles.Caregiver)]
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

    [HttpGet("me/paged")]
    public async Task<IActionResult> GetMyPage(int? status = null, int page = 1, int pageSize = 10)
    {
        try { return Ok(new { success = true, data = await _service.GetPageAsync(GetCurrentUserId(), status, page, pageSize) }); }
        catch (UnauthorizedAccessException e) { return Forbidden(e.Message); }
        catch (InvalidOperationException e) { return BadRequest(new { success = false, message = e.Message }); }
    }

    [HttpGet("{requestId:guid}")]
    public async Task<IActionResult> GetDetail(Guid requestId)
    {
        try { return Ok(new { success = true, data = await _service.GetDetailAsync(GetCurrentUserId(), requestId) }); }
        catch (UnauthorizedAccessException e) { return Forbidden(e.Message); }
        catch (KeyNotFoundException e) { return NotFound(new { success = false, message = e.Message }); }
    }

    [HttpGet("{requestId:guid}/documents/{documentId:guid}/read-url")]
    public async Task<IActionResult> GetDocumentUrl(Guid requestId, Guid documentId)
    {
        Response.Headers.CacheControl = "no-store";
        try { return Ok(new { success = true, data = await _service.GetDocumentUrlAsync(GetCurrentUserId(), requestId, documentId) }); }
        catch (UnauthorizedAccessException e) { return Forbidden(e.Message); }
        catch (KeyNotFoundException e) { return NotFound(new { success = false, message = e.Message }); }
        catch (InvalidOperationException) { return StatusCode(503, new { success = false, message = "Kho tài liệu chưa sẵn sàng." }); }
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
        catch (InvalidOperationException exception) when (exception.Message.Contains("AzureBlob"))
        { return StatusCode(503, new { success = false, message = "Kho tài liệu chưa được cấu hình." }); }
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
