using CareNest_Web.Models.Booking;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class BookingsController(AuthSessionService auth, FamilyApiService api) : Controller
{
    private async Task<(IActionResult? Blocked, bool IsFamily)> CheckAccessAsync(CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return (RedirectToAction("Login", "Auth"), false);
        var family = session.User.Roles.Contains("Family", StringComparer.OrdinalIgnoreCase);
        var caregiver = session.User.Roles.Contains("Caregiver", StringComparer.OrdinalIgnoreCase);
        return family || caregiver ? (null, family) : (View("~/Views/Shared/AccessDenied.cshtml"), false);
    }

    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var (blocked, family) = await CheckAccessAsync(cancellationToken);
        if (blocked is not null) return blocked;
        var result = await api.SendAsync<BookingListResponse>(HttpMethod.Get,
            $"api/bookings/{(family ? "family" : "caregiver")}?page=1&pageSize=50", null, cancellationToken);
        return View(new BookingPage { Items = result.Data?.Items ?? [], Total = result.Data?.Total ?? 0,
            IsFamily = family, Error = result.Success ? null : result.Message });
    }

    [HttpGet]
    public async Task<IActionResult> Create(Guid? applicationId, CancellationToken cancellationToken)
    {
        var (blocked, family) = await CheckAccessAsync(cancellationToken);
        if (blocked is not null) return blocked;
        if (!family) return Forbid();
        var result = await api.SendAsync<List<ApprovedApplication>>(HttpMethod.Get,
            "api/bookings/family/approved-applications", null, cancellationToken);
        return View(new BookingCreatePage { Applications = result.Data ?? [],
            CareApplicationId = applicationId ?? Guid.Empty, Error = result.Success ? null : result.Message });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(BookingCreatePage form, string[] slots, CancellationToken cancellationToken)
    {
        var (blocked, family) = await CheckAccessAsync(cancellationToken);
        if (blocked is not null) return blocked;
        if (!family) return Forbid();
        var schedule = new List<object>();
        foreach (var value in slots)
        {
            var parts = value.Split(':');
            if (parts.Length != 2 || !int.TryParse(parts[0], out var day) || !int.TryParse(parts[1], out var time) ||
                day is < 0 or > 6 || time is < 0 or > 3) continue;
            schedule.Add(new { DayOfWeek = day, TimeSlot = time });
        }
        if (form.CareApplicationId == Guid.Empty || !form.StartDate.HasValue || !form.EndDate.HasValue ||
            form.EndDate < form.StartDate || schedule.Count == 0)
        {
            TempData["Notice"] = "Chọn ứng viên, ngày bắt đầu/kết thúc và ít nhất một ca chăm sóc.";
            return RedirectToAction(nameof(Create), new { applicationId = form.CareApplicationId });
        }
        var result = await api.SendAsync<BookingItem>(HttpMethod.Post, "api/bookings",
            new { form.CareApplicationId, form.StartDate, form.EndDate, form.AgreedRate,
                ScheduleSlots = schedule }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã tạo lịch chăm sóc và Care Agreement." : result.Message;
        return result.Success && result.Data is not null ? RedirectToAction(nameof(Detail), new { id = result.Data.Id }) :
            RedirectToAction(nameof(Create), new { applicationId = form.CareApplicationId });
    }

    [HttpGet]
    public async Task<IActionResult> Detail(Guid id, CancellationToken cancellationToken)
    {
        var (blocked, family) = await CheckAccessAsync(cancellationToken);
        if (blocked is not null) return blocked;
        var result = await api.SendAsync<BookingItem>(HttpMethod.Get, $"api/bookings/{id}", null, cancellationToken);
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null)
        {
            TempData["Notice"] = result.Message;
            return RedirectToAction(nameof(Index));
        }
        ViewData["IsFamily"] = family;
        return View(result.Data);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Respond(Guid id, bool accept, string? declineReason,
        CancellationToken cancellationToken)
    {
        var (blocked, family) = await CheckAccessAsync(cancellationToken);
        if (blocked is not null) return blocked;
        if (family) return Forbid();
        if (!accept && string.IsNullOrWhiteSpace(declineReason))
        {
            TempData["Notice"] = "Vui lòng nhập lý do từ chối.";
            return RedirectToAction(nameof(Detail), new { id });
        }
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/bookings/{id}/respond", new { Accept = accept, DeclineReason = declineReason }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã phản hồi lịch chăm sóc." : result.Message;
        return RedirectToAction(nameof(Detail), new { id });
    }

    [HttpGet]
    public async Task<IActionResult> Agreements(CancellationToken cancellationToken)
    {
        var (blocked, family) = await CheckAccessAsync(cancellationToken);
        if (blocked is not null) return blocked;
        var result = await api.SendAsync<AgreementListResponse>(HttpMethod.Get,
            $"api/contracts/{(family ? "family" : "caregiver")}?page=1&pageSize=50", null, cancellationToken);
        return View(new AgreementPage { Items = result.Data?.Items ?? [], IsFamily = family,
            Error = result.Success ? null : result.Message });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Sign(Guid id, Guid bookingId, CancellationToken cancellationToken)
    {
        var (blocked, _) = await CheckAccessAsync(cancellationToken);
        if (blocked is not null) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/contracts/{id}/sign", null, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã ký Care Agreement." : result.Message;
        return RedirectToAction(nameof(Detail), new { id = bookingId });
    }
}
