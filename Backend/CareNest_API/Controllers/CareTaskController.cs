using System.Security.Claims;
using CareNest_API.DTOs.CareTask;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize]
[Route("api/care-tasks")]
public sealed class CareTaskController : ControllerBase
{
    private readonly ICareTaskService _service;

    public CareTaskController(ICareTaskService service) => _service = service;

    [HttpGet("family/contracts")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> GetFamilyContracts() =>
        Ok(new { success = true, data = await _service.GetFamilyContractsAsync(GetCurrentUserId()) });

    [HttpGet("family/occurrences")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> GetFamilyOccurrences([FromQuery] Guid contractId, [FromQuery] DateOnly date)
    {
        try { return Ok(new { success = true, data = await _service.GetFamilyOccurrencesAsync(GetCurrentUserId(), contractId, date) }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpGet("templates/{templateId:guid}")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> GetTemplate(Guid templateId)
    {
        try { return Ok(new { success = true, data = await _service.GetTemplateAsync(GetCurrentUserId(), templateId) }); }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
    }

    [HttpPost("templates")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> CreateTemplate([FromBody] CreateCareTaskTemplateRequest request)
    {
        try
        {
            var result = await _service.CreateTemplateAsync(GetCurrentUserId(), request);
            return CreatedAtAction(nameof(GetTemplate), new { templateId = result.Id }, new { success = true, data = result });
        }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpPut("templates/{templateId:guid}")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> UpdateTemplate(Guid templateId, [FromBody] UpdateCareTaskTemplateRequest request)
    {
        try { return Ok(new { success = true, data = await _service.UpdateTemplateAsync(GetCurrentUserId(), templateId, request) }); }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpDelete("templates/{templateId:guid}")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> DeleteTemplate(Guid templateId)
    {
        try
        {
            await _service.DeleteTemplateAsync(GetCurrentUserId(), templateId);
            return Ok(new { success = true, message = "Đã xóa nhiệm vụ chăm sóc." });
        }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
    }

    [HttpGet("caregiver")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> GetCaregiverOccurrences([FromQuery] DateOnly fromDate, [FromQuery] DateOnly toDate)
    {
        try { return Ok(new { success = true, data = await _service.GetCaregiverOccurrencesAsync(GetCurrentUserId(), fromDate, toDate) }); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpGet("caregiver/today")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> GetCaregiverToday()
    {
        var today = DateOnly.FromDateTime(TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.UtcNow, "SE Asia Standard Time"));
        return Ok(new { success = true, data = await _service.GetCaregiverOccurrencesAsync(GetCurrentUserId(), today, today) });
    }

    [HttpGet("occurrences/{occurrenceId:guid}")]
    [Authorize(Roles = "Family,Caregiver")]
    public async Task<IActionResult> GetOccurrence(Guid occurrenceId)
    {
        try { return Ok(new { success = true, data = await _service.GetOccurrenceAsync(GetCurrentUserId(), occurrenceId) }); }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
    }

    [HttpPost("occurrences/{occurrenceId:guid}/complete")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> CompleteOccurrence(Guid occurrenceId, [FromBody] CompleteCareTaskOccurrenceRequest request)
    {
        try { return Ok(new { success = true, data = await _service.CompleteOccurrenceAsync(GetCurrentUserId(), occurrenceId, request) }); }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (UnauthorizedAccessException exception) { return Forbid(exception.Message); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpPost("occurrences/{occurrenceId:guid}/evidences")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> UploadEvidence(Guid occurrenceId, [FromForm] UploadCareTaskEvidenceRequest request, CancellationToken cancellationToken)
    {
        try { return Ok(new { success = true, data = await _service.UploadEvidenceAsync(GetCurrentUserId(), occurrenceId, request, cancellationToken) }); }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (UnauthorizedAccessException exception) { return Forbid(exception.Message); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    [HttpDelete("occurrences/{occurrenceId:guid}/evidences/{evidenceId:guid}")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> DeleteEvidence(Guid occurrenceId, Guid evidenceId, CancellationToken cancellationToken)
    {
        try
        {
            await _service.DeleteEvidenceAsync(GetCurrentUserId(), occurrenceId, evidenceId, cancellationToken);
            return Ok(new { success = true, message = "Đã xóa minh chứng." });
        }
        catch (KeyNotFoundException exception) { return NotFound(new { success = false, message = exception.Message }); }
        catch (UnauthorizedAccessException exception) { return Forbid(exception.Message); }
        catch (InvalidOperationException exception) { return BadRequest(new { success = false, message = exception.Message }); }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId) ? userId : throw new UnauthorizedAccessException("Token không hợp lệ.");
    }
}
