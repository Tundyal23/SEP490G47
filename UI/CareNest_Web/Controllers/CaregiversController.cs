using CareNest_Web.Models.Family;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class CaregiversController(AuthSessionService auth, FamilyApiService api, CareNestApiClient publicApi) : FamilyPageController(auth)
{
    [HttpGet]
    public async Task<IActionResult> Index(string? keyword, string? city, int page = 1,
        CancellationToken cancellationToken = default)
    {
        page = Math.Max(page, 1);
        var path = $"api/caregivers?page={page}&pageSize=12&keyword={Uri.EscapeDataString(keyword ?? "")}&city={Uri.EscapeDataString(city ?? "")}";
        var result = Auth.Get() is null
            ? await publicApi.SendPublicAsync<CaregiverSearchResponse>(HttpMethod.Get, path, null, cancellationToken)
            : await api.SendAsync<CaregiverSearchResponse>(HttpMethod.Get, path, null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        ViewData["CanFavorites"] = Auth.Get()?.User.Roles.Contains("Family", StringComparer.OrdinalIgnoreCase) == true;
        return View("List", new CaregiverSearchPage { Items = result.Data?.Items ?? [],
            TotalCount = result.Data?.TotalCount ?? 0, Page = page, Keyword = keyword, City = city,
            Error = result.Success ? null : result.Message });
    }

    [HttpGet]
    public async Task<IActionResult> Favorites(int page = 1, CancellationToken cancellationToken = default)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        page = Math.Max(page, 1);
        var result = await api.SendAsync<CaregiverSearchResponse>(HttpMethod.Get,
            $"api/caregivers/favorites/me?page={page}&pageSize=12", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        ViewData["Favorites"] = true;
        return View("List", new CaregiverSearchPage { Items = result.Data?.Items ?? [],
            TotalCount = result.Data?.TotalCount ?? 0, Page = page,
            Error = result.Success ? null : result.Message });
    }

    [HttpGet]
    public async Task<IActionResult> Detail(Guid id, CancellationToken cancellationToken)
    {
        var result = Auth.Get() is null
            ? await publicApi.SendPublicAsync<CaregiverSearchItem>(HttpMethod.Get, $"api/caregivers/{id}", null, cancellationToken)
            : await api.SendAsync<CaregiverSearchItem>(HttpMethod.Get, $"api/caregivers/{id}", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null)
        {
            TempData["Notice"] = result.Message;
            return RedirectToAction(nameof(Index));
        }
        ViewData["CanContact"] = Auth.Get()?.User.Roles.Contains("Family", StringComparer.OrdinalIgnoreCase) == true;
        return View(result.Data);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ToggleFavorite(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/caregivers/{id}/favorite/toggle", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã cập nhật danh sách Caregiver yêu thích." : result.Message;
        return RedirectToAction(nameof(Detail), new { id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Contact(Guid id, string? message, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Post, "api/contact-requests",
            new { CaregiverProfileId = id, Message = message }, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã gửi yêu cầu liên hệ cho Caregiver." : result.Message;
        return RedirectToAction(nameof(Detail), new { id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Report(Guid id, string reason, string? evidence,
        CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        if (string.IsNullOrWhiteSpace(reason) || reason.Length is < 5 or > 500 ||
            evidence?.Length > 2000)
        { TempData["Notice"] = "Nhập lý do từ 5 đến 500 ký tự."; return RedirectToAction(nameof(Detail), new { id }); }
        var profile = await api.SendAsync<CaregiverSearchItem>(HttpMethod.Get,
            $"api/caregivers/{id}", null, cancellationToken);
        if (!profile.Success || profile.Data is null || profile.Data.UserId == Guid.Empty)
        { TempData["Notice"] = "Không tìm thấy hồ sơ Caregiver."; return RedirectToAction(nameof(Detail), new { id }); }
        var result = await api.SendAsync<object>(HttpMethod.Post, $"api/reports/profiles/{profile.Data.UserId}",
            new { Reason = reason.Trim(), Evidence = evidence }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã gửi báo cáo để Moderator xem xét." : result.Message;
        return RedirectToAction(nameof(Detail), new { id });
    }
}
