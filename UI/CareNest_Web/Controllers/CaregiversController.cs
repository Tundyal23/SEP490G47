using CareNest_Web.Models;
using CareNest_Web.Models.Family;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class CaregiversController(AuthSessionService auth, FamilyApiService api, CareNestApiClient publicApi) : FamilyPageController(auth)
{
    [HttpGet]
    public async Task<IActionResult> Recommendations(Guid? careRequestId, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var requests = await api.SendAsync<List<CareRequestDto>>(HttpMethod.Get,
            "api/care-requests/my", null, cancellationToken);
        if (requests.StatusCode == 401) return ExpiredSession();
        var available = requests.Data ?? [];
        var selected = careRequestId ?? available.FirstOrDefault()?.Id;
        var page = new FamilyRecommendationsPage
        {
            CareRequests = available,
            SelectedCareRequestId = selected,
            Error = requests.Success ? null : requests.Message
        };
        if (selected.HasValue && available.Any(item => item.Id == selected.Value))
        {
            var result = await api.SendAsync<RecommendationList<RecommendedCaregiver>>(HttpMethod.Get,
                $"api/recommendations/caregivers-for-care-request/{selected.Value}?topK=10", null, cancellationToken);
            if (result.StatusCode == 401) return ExpiredSession();
            page.Items = result.Data?.Items ?? [];
            if (!result.Success) page.Error = result.Message;
        }
        return View(page);
    }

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
    [RequestSizeLimit(55 * 1024 * 1024)]
    public async Task<IActionResult> Report(Guid id, string reason, string? evidence, List<IFormFile>? files,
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
        var attachments = files?.Where(file => file.Length > 0).ToList() ?? [];
        if (attachments.Count > 6 || attachments.Sum(file => file.Length) > 50 * 1024 * 1024)
        { TempData["Notice"] = "Chỉ gửi tối đa 5 ảnh, 1 video và tổng dung lượng 50 MB."; return RedirectToAction(nameof(Detail), new { id }); }
        var result = attachments.Count == 0
            ? await api.SendAsync<object>(HttpMethod.Post, $"api/reports/profiles/{profile.Data.UserId}",
                new { Reason = reason.Trim(), Evidence = evidence }, cancellationToken)
            : await api.ReportWithMediaAsync($"api/reports/profiles/{profile.Data.UserId}/with-media",
                reason.Trim(), evidence, attachments, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã gửi báo cáo để Moderator xem xét." : result.Message;
        return RedirectToAction(nameof(Detail), new { id });
    }
}
