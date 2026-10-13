using System.Security.Claims;
using CareNest_API.DTOs.Review;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Route("api/reviews")]
public sealed class ReviewsController(IReviewService service) : ControllerBase
{
    [HttpGet("family/eligible-bookings")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> GetEligibleBookings([FromQuery] ReviewListQuery query)
    {
        try { return Ok(new { success = true, data = await service.GetEligibleBookingsAsync(GetCurrentUserId(), query) }); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("family/me")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> GetMyReviews([FromQuery] ReviewListQuery query)
    {
        try { return Ok(new { success = true, data = await service.GetForFamilyAsync(GetCurrentUserId(), query) }); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("caregiver/me")]
    [Authorize(Roles = "Caregiver")]
    public async Task<IActionResult> GetMyFeedback([FromQuery] CaregiverMyFeedbackQuery query)
    {
        if (!ModelState.IsValid)
            return ValidationProblem(ModelState);

        try { return Ok(new { success = true, data = await service.GetMyFeedbackAsync(GetCurrentUserId(), query) }); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpGet("{reviewId:guid}")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> GetDetail(Guid reviewId)
    {
        try { return Ok(new { success = true, data = await service.GetForFamilyAsync(GetCurrentUserId(), reviewId) }); }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
    }

    [HttpPost]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> Create([FromBody] CreateCaregiverReviewRequest request)
    {
        try
        {
            var result = await service.CreateAsync(GetCurrentUserId(), request);
            return CreatedAtAction(nameof(GetDetail), new { reviewId = result.Id }, new
            {
                success = true,
                message = "Đã gửi đánh giá Caregiver.",
                data = result
            });
        }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
        catch (InvalidOperationException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpPut("{reviewId:guid}")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> Update(Guid reviewId, [FromBody] UpdateCaregiverReviewRequest request)
    {
        try { return Ok(new { success = true, data = await service.UpdateAsync(GetCurrentUserId(), reviewId, request) }); }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
    }

    [HttpDelete("{reviewId:guid}")]
    [Authorize(Roles = "Family")]
    public async Task<IActionResult> Delete(Guid reviewId)
    {
        try
        {
            await service.DeleteAsync(GetCurrentUserId(), reviewId);
            return Ok(new { success = true, message = "Đã xóa đánh giá." });
        }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
    }

    [AllowAnonymous]
    [HttpGet("caregivers/{caregiverProfileId:guid}")]
    public async Task<IActionResult> GetCaregiverReviews(Guid caregiverProfileId, [FromQuery] ReviewListQuery query)
    {
        try { return Ok(new { success = true, data = await service.GetForCaregiverAsync(caregiverProfileId, query) }); }
        catch (KeyNotFoundException exception) { return NotFound(Fail(exception.Message)); }
        catch (ArgumentException exception) { return BadRequest(Fail(exception.Message)); }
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
