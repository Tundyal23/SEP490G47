using CareNest_Web.Models;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class NotificationsController(AuthSessionService auth, FamilyApiService api) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(int page = 1, CancellationToken cancellationToken = default)
    {
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        page = Math.Max(1, page);
        var result = await api.SendAsync<List<NotificationItem>>(HttpMethod.Get,
            $"api/notifications/me?page={page}&pageSize=20", null, cancellationToken);
        if (result.StatusCode == 401) return RedirectToAction("Login", "Auth");
        var items = result.Data ?? [];
        return View(new NotificationPage { Items = items, Total = items.Count,
            UnreadCount = items.Count(item => !item.IsRead), Page = page,
            Error = result.Success ? null : result.Message });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> MarkRead(Guid id, int page = 1, CancellationToken cancellationToken = default)
    {
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        var result = await api.SendAsync<object>(HttpMethod.Post, $"api/notifications/{id}/mark-read", null, cancellationToken);
        if (!result.Success) TempData["Notice"] = result.Message;
        return RedirectToAction(nameof(Index), new { page });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> MarkAllRead(CancellationToken cancellationToken)
    {
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        var result = await api.SendAsync<object>(HttpMethod.Post, "api/notifications/mark-all-read", null, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã đánh dấu tất cả thông báo là đã đọc." : result.Message;
        return RedirectToAction(nameof(Index));
    }
}
