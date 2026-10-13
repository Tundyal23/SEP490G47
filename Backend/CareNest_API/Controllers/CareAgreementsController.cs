using System.Security.Claims;
using CareNest_API.DTOs.Booking;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Family,Caregiver")]
[Route("api/contracts")]
[Route("api/care-agreements")]
public sealed class CareAgreementsController(IBookingService service) : ControllerBase
{
    [HttpGet("family")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> GetFamilyCareAgreements([FromQuery] FamilyCareAgreementListQuery query)
    {
        try
        {
            return Ok(new { success = true, data = await service.GetFamilyCareAgreementsAsync(GetCurrentUserId(), query) });
        }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("{contractId:guid}")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> GetFamilyCareAgreementDetail(Guid contractId)
    {
        try
        {
            return Ok(new { success = true, data = await service.GetFamilyCareAgreementDetailAsync(GetCurrentUserId(), contractId) });
        }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("caregiver")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> GetCaregiverCareAgreements([FromQuery] CaregiverCareAgreementListQuery query)
    {
        try
        {
            return Ok(new { success = true, data = await service.GetCaregiverCareAgreementsAsync(GetCurrentUserId(), query) });
        }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("caregiver/{contractId:guid}")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> GetCaregiverCareAgreementDetail(Guid contractId)
    {
        try
        {
            return Ok(new { success = true, data = await service.GetCaregiverCareAgreementDetailAsync(GetCurrentUserId(), contractId) });
        }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpPost("{contractId:guid}/sign")]
    public async Task<IActionResult> Sign(Guid contractId)
    {
        try
        {
            var result = await service.SignCareAgreementAsync(GetCurrentUserId(), contractId);
            return Ok(new { success = true, message = "Đã xác nhận Care Agreement.", data = result });
        }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("{contractId:guid}/download")]
    public async Task<IActionResult> Download(Guid contractId)
    {
        try
        {
            var document = await service.DownloadCareAgreementPdfAsync(GetCurrentUserId(), contractId);
            return File(document.Content, "application/pdf", document.FileName);
        }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId) ? userId : throw new UnauthorizedAccessException("Token không hợp lệ.");
    }

    private static object Fail(string message) => new { success = false, message };
}
