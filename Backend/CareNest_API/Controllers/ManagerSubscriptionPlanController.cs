using System.Security.Claims;
using CareNest_API.DTOs.Subcription;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Manager,FinanceStaff")]
[Route("api/manager/subscription-plans")]
[Route("api/finance/subscription-plans")]
public sealed class ManagerSubscriptionPlanController : ControllerBase
{
    private readonly IManagerSubscriptionPlanService _service;

    public ManagerSubscriptionPlanController(IManagerSubscriptionPlanService service) => _service = service;

    [HttpGet]
    public async Task<IActionResult> GetPlans([FromQuery] ManagerSubscriptionPlanListQuery query)
    {
        try
        {
            return Ok(new { success = true, data = await _service.GetPlansAsync(query) });
        }
        catch (InvalidOperationException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetPlanDetail(Guid id)
    {
        var result = await _service.GetPlanDetailAsync(id);
        return result == null
            ? NotFound(new { success = false, message = "Không tìm thấy gói subscription." })
            : Ok(new { success = true, data = result });
    }

    [HttpPost]
    public async Task<IActionResult> CreatePlan([FromBody] ManagerSubscriptionPlanUpsertRequest request)
    {
        if (!ModelState.IsValid)
            return BadRequest(new { success = false, message = "Dữ liệu gói subscription không hợp lệ." });

        try
        {
            var result = await _service.CreatePlanAsync(GetCurrentUserId(), request);
            return CreatedAtAction(nameof(GetPlanDetail), new { id = result.Id }, new
            {
                success = true,
                message = "Tạo gói subscription thành công.",
                data = result
            });
        }
        catch (InvalidOperationException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    [HttpPut("{id:guid}")]
    public async Task<IActionResult> UpdatePlan(Guid id, [FromBody] ManagerSubscriptionPlanUpsertRequest request)
    {
        if (!ModelState.IsValid)
            return BadRequest(new { success = false, message = "Dữ liệu gói subscription không hợp lệ." });

        try
        {
            return Ok(new
            {
                success = true,
                message = "Cập nhật gói subscription thành công.",
                data = await _service.UpdatePlanAsync(id, GetCurrentUserId(), request)
            });
        }
        catch (KeyNotFoundException exception)
        {
            return NotFound(new { success = false, message = exception.Message });
        }
        catch (InvalidOperationException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    [HttpPatch("{id:guid}/status")]
    public async Task<IActionResult> UpdatePlanStatus(Guid id, [FromBody] ManagerSubscriptionPlanStatusRequest request)
    {
        try
        {
            return Ok(new
            {
                success = true,
                message = request.IsActive ? "Đã kích hoạt gói subscription." : "Đã vô hiệu hóa gói subscription.",
                data = await _service.UpdatePlanStatusAsync(id, GetCurrentUserId(), request.IsActive)
            });
        }
        catch (KeyNotFoundException exception)
        {
            return NotFound(new { success = false, message = exception.Message });
        }
    }

    [HttpPatch("display-order")]
    public async Task<IActionResult> UpdateDisplayOrder([FromBody] ManagerSubscriptionPlanDisplayOrderRequest request)
    {
        if (!ModelState.IsValid)
            return BadRequest(new { success = false, message = "Danh sách thứ tự hiển thị không hợp lệ." });

        try
        {
            return Ok(new
            {
                success = true,
                message = "Đã cập nhật thứ tự hiển thị gói subscription.",
                data = await _service.UpdateDisplayOrderAsync(GetCurrentUserId(), request)
            });
        }
        catch (KeyNotFoundException exception)
        {
            return NotFound(new { success = false, message = exception.Message });
        }
        catch (InvalidOperationException exception)
        {
            return BadRequest(new { success = false, message = exception.Message });
        }
    }

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId)
            ? userId
            : throw new UnauthorizedAccessException("Không xác định được người dùng hiện tại.");
    }
}
