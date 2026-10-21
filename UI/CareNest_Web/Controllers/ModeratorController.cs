using CareNest_Web.Models.Moderator;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class ModeratorController(AuthSessionService auth, FamilyApiService api) : RolePageController(auth)
{
    [HttpGet]
    public async Task<IActionResult> Reports(int? status = 0, string? entityType = null, string? search = null, int page = 1,
        CancellationToken cancellationToken = default)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var query = $"?page={Math.Max(page, 1)}&pageSize=10" + (status.HasValue ? $"&status={status.Value}" : "")
            + (entityType is "CareRequest" or "Profile" or "Message" ? $"&entityType={entityType}" : "")
            + (string.IsNullOrWhiteSpace(search) ? "" : $"&search={Uri.EscapeDataString(search.Trim())}");
        var result = await api.SendAsync<PagedModeratorItems<ModeratorReport>>(HttpMethod.Get,
            "api/reports/moderator-view-report-list" + query, null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        ViewData["ApiError"] = result.Success ? null : result.Message;
        ViewData["Status"] = status;
        ViewData["EntityType"] = entityType;
        ViewData["Search"] = search;
        return View(result.Data ?? new PagedModeratorItems<ModeratorReport>());
    }

    [HttpGet]
    public async Task<IActionResult> Report(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<ModeratorReport>(HttpMethod.Get,
            $"api/reports/moderator-view-report-detail/{id}", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null)
        {
            TempData["Notice"] = result.Message;
            return RedirectToAction(nameof(Reports));
        }
        return View(result.Data);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ResolveReport(Guid id, int severity, string resolution,
        string actionTaken, string? offenderNotificationMessage, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        if (severity is < 0 or > 2 || string.IsNullOrWhiteSpace(resolution) || string.IsNullOrWhiteSpace(actionTaken))
        {
            TempData["Notice"] = "Nhập đầy đủ kết quả và hành động xử lý.";
            return RedirectToAction(nameof(Report), new { id });
        }
        var result = await api.SendAsync<object>(HttpMethod.Patch,
            $"api/reports/moderator-resolve-report/{id}",
            new { Severity = severity, Resolution = resolution, ActionTaken = actionTaken,
                OffenderNotificationMessage = offenderNotificationMessage }, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã xử lý báo cáo." : result.Message;
        return RedirectToAction(nameof(Report), new { id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ToggleReport(Guid id, bool isActive, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Patch,
            $"api/reports/moderator-toggle-report-status/{id}", new { IsActive = isActive }, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã cập nhật trạng thái báo cáo." : result.Message;
        return RedirectToAction(nameof(Report), new { id });
    }

    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<ModeratorDashboard>(HttpMethod.Get, "moderator/dashboard", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        ViewData["ApiError"] = result.Success ? null : result.Message;
        return View(result.Data ?? new ModeratorDashboard());
    }

    [HttpGet]
    public async Task<IActionResult> CareRequests(string? search, int? moderationStatus = 0, int page = 1,
        CancellationToken cancellationToken = default)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var query = $"?page={Math.Max(page, 1)}&pageSize=10&search={Uri.EscapeDataString(search ?? "")}" +
            (moderationStatus.HasValue ? $"&moderationStatus={moderationStatus.Value}" : "");
        var result = await api.SendAsync<PagedModeratorItems<ModeratorCareRequest>>(HttpMethod.Get,
            "api/care-requests/moderator-view-care-list" + query, null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        ViewData["ApiError"] = result.Success ? null : result.Message;
        ViewData["Search"] = search;
        ViewData["ModerationStatus"] = moderationStatus;
        return View(result.Data ?? new PagedModeratorItems<ModeratorCareRequest>());
    }

    [HttpGet]
    public async Task<IActionResult> CareRequest(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<ModeratorCareRequest>(HttpMethod.Get,
            $"api/care-requests/moderator-view-care-detail/{id}", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null)
        {
            TempData["Notice"] = result.Message;
            return RedirectToAction(nameof(CareRequests));
        }
        return View(result.Data);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ReviewCareRequest(Guid id, int action, string? note,
        CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        if (action is not (1 or 2) || action == 2 && string.IsNullOrWhiteSpace(note))
        {
            TempData["Notice"] = "Vui lòng chọn quyết định và nhập lý do nếu từ chối.";
            return RedirectToAction(nameof(CareRequest), new { id });
        }
        var result = await api.SendAsync<object>(HttpMethod.Patch,
            $"api/care-requests/moderator-review-care-request/{id}", new { Action = action, Note = note }, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã xử lý yêu cầu chăm sóc." : result.Message;
        return RedirectToAction(nameof(CareRequest), new { id });
    }

    [HttpGet]
    public async Task<IActionResult> Verifications(int? status = 1, int? requestType = null, int page = 1,
        CancellationToken cancellationToken = default)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var query = $"?page={Math.Max(page, 1)}&pageSize=10" + (status.HasValue ? $"&status={status.Value}" : "")
            + (requestType is >= 1 and <= 3 ? $"&requestType={requestType.Value}" : "");
        var result = await api.SendAsync<PagedModeratorItems<ModeratorVerification>>(HttpMethod.Get,
            "api/moderation/verifications" + query, null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        ViewData["ApiError"] = result.Success ? null : result.Message;
        ViewData["Status"] = status;
        ViewData["RequestType"] = requestType;
        return View(result.Data ?? new PagedModeratorItems<ModeratorVerification>());
    }

    [HttpGet]
    public async Task<IActionResult> Verification(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<ModeratorVerification>(HttpMethod.Get,
            $"api/moderation/verifications/{id}", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null)
        {
            TempData["Notice"] = result.Message;
            return RedirectToAction(nameof(Verifications));
        }
        return View(result.Data);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ReviewVerification(Guid id, bool approve, string? reason,
        CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        if (!approve && string.IsNullOrWhiteSpace(reason))
        {
            TempData["Notice"] = "Vui lòng nhập lý do từ chối.";
            return RedirectToAction(nameof(Verification), new { id });
        }
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/moderation/verifications/{id}/{(approve ? "approve" : "reject")}",
            approve ? null : new { Reason = reason }, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã xử lý yêu cầu xác minh." : result.Message;
        return RedirectToAction(nameof(Verification), new { id });
    }
}
