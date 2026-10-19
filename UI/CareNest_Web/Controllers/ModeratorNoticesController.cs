using CareNest_Web.Models.Moderator;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class ModeratorNoticesController(AuthSessionService auth, FamilyApiService api) : RolePageController(auth)
{
    [HttpGet]
    public async Task<IActionResult> Index(int page = 1, CancellationToken cancellationToken = default)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        page = Math.Max(1, page);
        var result = await api.SendAsync<ModeratorSentNoticeList>(HttpMethod.Get,
            $"api/moderation/notifications?page={page}&pageSize=20", null, cancellationToken);
        return View(new ModeratorNoticePage { Items = result.Data?.Items ?? [],
            TotalCount = result.Data?.TotalCount ?? 0, Page = page,
            Error = result.Success ? null : result.Message });
    }

    [HttpGet]
    public async Task<IActionResult> Create(Guid? recipientUserId, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        ViewData["RecipientUserId"] = recipientUserId;
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(Guid recipientUserId, string title, string content,
        CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        if (recipientUserId == Guid.Empty || string.IsNullOrWhiteSpace(title) || string.IsNullOrWhiteSpace(content) ||
            title.Length > 200 || content.Length > 1000)
        { ViewData["Error"] = "Nhập mã người nhận, tiêu đề và nội dung hợp lệ."; return View(); }
        var result = await api.SendAsync<object>(HttpMethod.Post, "api/moderation/notifications",
            new { RecipientUserId = recipientUserId, Title = title.Trim(), Content = content.Trim() }, cancellationToken);
        if (!result.Success) { ViewData["Error"] = result.Message; return View(); }
        TempData["Notice"] = "Đã gửi thông báo cho người dùng.";
        return RedirectToAction(nameof(Index));
    }
}
