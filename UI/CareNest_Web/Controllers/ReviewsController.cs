using CareNest_Web.Models;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class ReviewsController(AuthSessionService auth, FamilyApiService api,
    CareNestApiClient publicApi) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        var family = session.User.Roles.Contains("Family", StringComparer.OrdinalIgnoreCase);
        if (!family && !session.User.Roles.Contains("Caregiver", StringComparer.OrdinalIgnoreCase))
            return View("~/Views/Shared/AccessDenied.cshtml");
        var path = family ? "api/reviews/family/me?page=1&pageSize=50" : "api/reviews/caregiver/me?page=1&pageSize=50";
        var reviews = await api.SendAsync<ReviewList>(HttpMethod.Get, path, null, cancellationToken);
        var page = new ReviewPage { IsFamily = family, Items = reviews.Data?.Items ?? [],
            AverageRating = reviews.Data?.AverageRating, Error = reviews.Success ? null : reviews.Message };
        if (family)
        {
            var eligible = await api.SendAsync<ReviewEligibleList>(HttpMethod.Get,
                "api/reviews/family/eligible-bookings?page=1&pageSize=50", null, cancellationToken);
            page.EligibleBookings = eligible.Data?.Items ?? [];
            if (!eligible.Success) page.Error ??= eligible.Message;
        }
        return View(page);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(Guid bookingRecordId, int rating, string? comment,
        CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        if (!session.User.Roles.Contains("Family", StringComparer.OrdinalIgnoreCase)) return Forbid();
        if (bookingRecordId == Guid.Empty || rating is < 1 or > 5 || comment?.Length > 2000)
        { TempData["Notice"] = "Chọn lịch chăm sóc và đánh giá từ 1 đến 5 sao."; return RedirectToAction(nameof(Index)); }
        var result = await api.SendAsync<object>(HttpMethod.Post, "api/reviews",
            new { BookingRecordId = bookingRecordId, Rating = rating, Comment = comment }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã gửi đánh giá Caregiver." : result.Message;
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Update(Guid id, int rating, string? comment, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        if (!session.User.Roles.Contains("Family", StringComparer.OrdinalIgnoreCase)) return Forbid();
        if (rating is < 1 or > 5 || comment?.Length > 2000)
        { TempData["Notice"] = "Đánh giá phải từ 1 đến 5 sao."; return RedirectToAction(nameof(Index)); }
        var result = await api.SendAsync<object>(HttpMethod.Put, $"api/reviews/{id}",
            new { Rating = rating, Comment = comment }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã cập nhật đánh giá." : result.Message;
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(Guid id, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        if (!session.User.Roles.Contains("Family", StringComparer.OrdinalIgnoreCase)) return Forbid();
        var result = await api.SendAsync<object>(HttpMethod.Delete, $"api/reviews/{id}", null, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã xóa đánh giá." : result.Message;
        return RedirectToAction(nameof(Index));
    }

    [HttpGet]
    public async Task<IActionResult> Caregiver(Guid id, CancellationToken cancellationToken)
    {
        var result = await publicApi.SendPublicAsync<ReviewList>(HttpMethod.Get,
            $"api/reviews/caregivers/{id}?page=1&pageSize=50", null, cancellationToken);
        if (result.StatusCode == 404) return NotFound();
        ViewData["Error"] = result.Success ? null : result.Message;
        return View(result.Data ?? new ReviewList());
    }
}
