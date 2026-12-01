using System.Security.Claims;
using CareNest_API.DTOs.CareApplication;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize]
[Route("api")]
public class CareApplicationsController : ControllerBase
{
    private readonly ICareApplicationService _careApplicationService;

    public CareApplicationsController(ICareApplicationService careApplicationService) =>
        _careApplicationService = careApplicationService;

    [HttpPost("care-requests/{careRequestId:guid}/apply")]
    public async Task<IActionResult> Apply(Guid careRequestId)
    {
        if (!User.IsInRole("Caregiver"))
            return StatusCode(StatusCodes.Status403Forbidden, Fail("Chỉ người chăm sóc mới có quyền ứng tuyển yêu cầu chăm sóc."));

        var result = await _careApplicationService.ApplyAsync(GetCurrentUserId(), careRequestId);
        if (!result.IsSuccess)
        {
            return result.ErrorCode switch
            {
                "CARE_REQUEST_NOT_FOUND" => NotFound(Fail(result.Message!)),
                "ALREADY_APPLIED" => Conflict(Fail(result.Message!)),
                "APPLICATION_BUSY" => StatusCode(StatusCodes.Status503ServiceUnavailable, Fail(result.Message!)),
                "NOT_CAREGIVER" or "MISSING_REQUIRED_VERIFICATIONS" or "CARE_REQUEST_NOT_OPEN" or
                    "OWN_CARE_REQUEST" or "MONTHLY_LIMIT_REACHED" => BadRequest(Fail(result.Message!)),
                _ => BadRequest(Fail(result.Message ?? "Không thể ứng tuyển yêu cầu chăm sóc."))
            };
        }

        return Ok(new
        {
            success = true,
            data = new
            {
                applicationId = result.ApplicationId,
                careRequestId = result.CareRequestId,
                familyUserId = result.FamilyUserId,
                isReapplied = result.IsReapplied
            },
            message = result.Message
        });
    }

    [HttpGet("care-applications/me")]
    public async Task<IActionResult> GetMyApplications([FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        if (!User.IsInRole("Caregiver"))
            return StatusCode(StatusCodes.Status403Forbidden, Fail("Chỉ người chăm sóc mới có quyền xem lịch sử ứng tuyển."));

        var result = await _careApplicationService.GetMyApplicationsAsync(GetCurrentUserId(), page, pageSize);
        if (result == null)
            return BadRequest(Fail("Tài khoản chưa có hồ sơ người chăm sóc."));

        return Ok(new
        {
            success = true,
            total = result.Total,
            page = result.Page,
            pageSize = result.PageSize,
            data = result.Items
        });
    }

    [HttpGet("care-applications/me/history")]
    public async Task<IActionResult> GetMyApplicationHistory([FromQuery] CaregiverApplicationHistoryQuery query)
    {
        if (!User.IsInRole("Caregiver"))
            return StatusCode(StatusCodes.Status403Forbidden, Fail("Chỉ người chăm sóc mới có quyền xem lịch sử ứng tuyển."));

        try
        {
            var result = await _careApplicationService.GetMyApplicationHistoryAsync(GetCurrentUserId(), query);
            if (result == null)
                return BadRequest(Fail("Tài khoản chưa có hồ sơ người chăm sóc."));

            return Ok(new { success = true, data = result });
        }
        catch (ArgumentException exception)
        {
            return BadRequest(Fail(exception.Message));
        }
    }

    [HttpPost("care-applications/{applicationId:guid}/withdraw")]
    public async Task<IActionResult> Withdraw(Guid applicationId)
    {
        if (!User.IsInRole("Caregiver"))
            return StatusCode(StatusCodes.Status403Forbidden, Fail("Chỉ người chăm sóc mới có quyền hủy đơn ứng tuyển."));

        var result = await _careApplicationService.WithdrawAsync(GetCurrentUserId(), applicationId);
        if (!result.IsSuccess)
        {
            return result.ErrorCode switch
            {
                "APPLICATION_NOT_FOUND" => NotFound(Fail(result.Message!)),
                _ => BadRequest(Fail(result.Message ?? "Không thể hủy đơn ứng tuyển."))
            };
        }

        return Ok(new { success = true, message = result.Message });
    }

    [HttpGet("care-requests/{careRequestId:guid}/applications")]
    public async Task<IActionResult> GetForFamily(Guid careRequestId, [FromQuery] int? status = null)
    {
        if (!User.IsInRole("Family"))
            return StatusCode(StatusCodes.Status403Forbidden, Fail("Chỉ Family mới có quyền xem đơn ứng tuyển."));

        var result = await _careApplicationService.GetForFamilyAsync(GetCurrentUserId(), careRequestId, status);
        if (result.ErrorCode != null)
        {
            return result.ErrorCode switch
            {
                "CARE_REQUEST_NOT_FOUND" => NotFound(Fail(result.Message!)),
                _ => BadRequest(Fail(result.Message!))
            };
        }

        return Ok(new { success = true, data = result.Data });
    }

    [HttpGet("care-applications/relationship/caregivers/{caregiverUserId:guid}")]
    public async Task<IActionResult> GetFamilyRelationship(Guid caregiverUserId)
    {
        if (!User.IsInRole("Family"))
            return StatusCode(StatusCodes.Status403Forbidden, Fail("Chỉ Family mới có quyền xem trạng thái ứng tuyển."));

        var relationship = await _careApplicationService.GetFamilyRelationshipAsync(
            GetCurrentUserId(),
            caregiverUserId);
        if (relationship == null)
            return BadRequest(Fail("Tài khoản chưa có hồ sơ Family."));

        return Ok(new { success = true, data = relationship });
    }

    [HttpPost("care-applications/{applicationId:guid}/review")]
    public async Task<IActionResult> Review(Guid applicationId, [FromBody] ReviewCareApplicationRequest? request)
    {
        if (!User.IsInRole("Family"))
            return StatusCode(StatusCodes.Status403Forbidden, Fail("Chỉ Family mới có quyền duyệt đơn ứng tuyển."));

        var result = await _careApplicationService.ReviewAsync(GetCurrentUserId(), applicationId, request);
        if (!result.IsSuccess)
        {
            return result.ErrorCode switch
            {
                "APPLICATION_NOT_FOUND" => NotFound(Fail(result.Message!)),
                "FORBIDDEN" => StatusCode(StatusCodes.Status403Forbidden, Fail(result.Message!)),
                _ => BadRequest(Fail(result.Message ?? "Không thể xử lý đơn ứng tuyển."))
            };
        }

        return Ok(new
        {
            success = true,
            data = new
            {
                applicationId = result.ApplicationId,
                careRequestId = result.CareRequestId,
                status = result.Status,
                statusLabel = result.StatusLabel,
                reviewedAt = result.ReviewedAt,
                rejectionReason = result.RejectionReason,
                caregiverUserId = result.CaregiverUserId
            },
            message = result.Message
        });
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId)
            ? userId
            : throw new UnauthorizedAccessException("Token không hợp lệ.");
    }

    private static object Fail(string message) => new { success = false, message };
}
