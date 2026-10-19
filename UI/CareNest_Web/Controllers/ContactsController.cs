using CareNest_Web.Models.Family;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class ContactsController(AuthSessionService auth, FamilyApiService api) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        var family = session.User.Roles.Contains("Family", StringComparer.OrdinalIgnoreCase);
        var caregiver = session.User.Roles.Contains("Caregiver", StringComparer.OrdinalIgnoreCase);
        if (!family && !caregiver) return View("~/Views/Shared/AccessDenied.cshtml");
        var path = $"api/contact-requests/{(family ? "family" : "caregiver")}?page=1&pageSize=50";
        var result = await api.SendAsync<ContactRequestListResponse>(HttpMethod.Get, path, null, cancellationToken);
        if (result.StatusCode == 401) return RedirectToAction("Login", "Auth");
        return View(new ContactRequestPage { Items = result.Data?.Items ?? [], Total = result.Data?.Total ?? 0,
            IsFamily = family, Error = result.Success ? null : result.Message });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Cancel(Guid id, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        if (!session.User.Roles.Contains("Family", StringComparer.OrdinalIgnoreCase)) return Forbid();
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/contact-requests/{id}/cancel", null, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã hủy yêu cầu liên hệ." : result.Message;
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Respond(Guid id, int action, string? responseMessage,
        CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        if (!session.User.Roles.Contains("Caregiver", StringComparer.OrdinalIgnoreCase)) return Forbid();
        if (action is not (1 or 2)) { TempData["Notice"] = "Lựa chọn không hợp lệ."; return RedirectToAction(nameof(Index)); }
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/contact-requests/{id}/respond", new { Action = action, ResponseMessage = responseMessage }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã phản hồi yêu cầu liên hệ." : result.Message;
        return RedirectToAction(nameof(Index));
    }

    private sealed class ContactRequestListResponse
    {
        public List<ContactRequestItem> Items { get; set; } = [];
        public int Total { get; set; }
    }
}
