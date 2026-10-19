using CareNest_Web.Models;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class MessagesController(AuthSessionService auth, FamilyApiService api) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        var result = await api.SendAsync<List<ChatConversation>>(HttpMethod.Get,
            "api/communication/conversations", null, cancellationToken);
        if (!result.Success) ViewData["Error"] = result.Message;
        return View(result.Data ?? []);
    }

    [HttpGet]
    public async Task<IActionResult> Conversation(Guid id, int page = 1, CancellationToken cancellationToken = default)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        page = Math.Max(1, page);
        var result = await api.SendAsync<ChatHistory>(HttpMethod.Get,
            $"api/communication/conversations/{id}/messages?page={page}&pageSize=30", null, cancellationToken);
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null) { TempData["Notice"] = result.Message; return RedirectToAction(nameof(Index)); }
        ViewData["CanUnblock"] = result.Data.BlockedByUserId == session.User.Id;
        return View(result.Data);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Start(Guid otherUserId, CancellationToken cancellationToken)
    {
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        var result = await api.SendAsync<ChatConversation>(HttpMethod.Post,
            "api/communication/conversations", new { OtherUserId = otherUserId }, cancellationToken);
        if (!result.Success || result.Data is null) { TempData["Notice"] = result.Message; return RedirectToAction(nameof(Index)); }
        return RedirectToAction(nameof(Conversation), new { id = result.Data.Id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Send(Guid id, string content, CancellationToken cancellationToken)
    {
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        if (string.IsNullOrWhiteSpace(content) || content.Length > 2000)
        { TempData["Notice"] = "Nội dung tin nhắn phải từ 1 đến 2000 ký tự."; return RedirectToAction(nameof(Conversation), new { id }); }
        var result = await api.SendAsync<ChatMessage>(HttpMethod.Post,
            $"api/communication/conversations/{id}/messages", new { Content = content.Trim(), MessageType = 1 }, cancellationToken);
        if (!result.Success) TempData["Notice"] = result.Message;
        return RedirectToAction(nameof(Conversation), new { id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> MarkRead(Guid id, CancellationToken cancellationToken)
    {
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        await api.SendAsync<object>(HttpMethod.Post, $"api/communication/conversations/{id}/mark-read", null, cancellationToken);
        return RedirectToAction(nameof(Conversation), new { id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ChangeStatus(Guid id, string action, CancellationToken cancellationToken)
    {
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        if (action is not ("block" or "unblock")) return RedirectToAction(nameof(Conversation), new { id });
        var result = await api.SendAsync<object>(HttpMethod.Patch,
            $"api/communication/conversations/{id}/status", new { Action = action }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã cập nhật trạng thái cuộc trò chuyện." : result.Message;
        return RedirectToAction(nameof(Conversation), new { id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(Guid id, Guid messageId, CancellationToken cancellationToken)
    {
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        var result = await api.SendAsync<object>(HttpMethod.Delete,
            $"api/communication/messages/{messageId}", null, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã xóa tin nhắn." : result.Message;
        return RedirectToAction(nameof(Conversation), new { id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Report(Guid id, Guid messageId, string reason, CancellationToken cancellationToken)
    {
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        if (string.IsNullOrWhiteSpace(reason) || reason.Length is < 5 or > 500)
        { TempData["Notice"] = "Nhập lý do báo cáo từ 5 đến 500 ký tự."; return RedirectToAction(nameof(Conversation), new { id }); }
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/communication/messages/{messageId}/report", new { Reason = reason.Trim() }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã gửi báo cáo tin nhắn." : result.Message;
        return RedirectToAction(nameof(Conversation), new { id });
    }
}
