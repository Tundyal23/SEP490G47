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
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        page = Math.Max(1, page);
        var result = await api.SendAsync<ChatHistory>(HttpMethod.Get,
            $"api/communication/conversations/{id}/messages?page={page}&pageSize=30", null, cancellationToken);
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null) { TempData["Notice"] = result.Message; return RedirectToAction(nameof(Index)); }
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
}
