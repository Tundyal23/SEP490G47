using CareNest_Web.Models;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class ModeratorFaqController(AuthSessionService auth, FamilyApiService api) : RolePageController(auth)
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search, int page = 1, CancellationToken cancellationToken = default)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        page = Math.Max(1, page);
        var result = await api.SendAsync<FaqList>(HttpMethod.Get,
            $"api/faq?page={page}&pageSize=10&search={Uri.EscapeDataString(search ?? "")}", null, cancellationToken);
        return View(new FaqPage { Items = result.Data?.Items ?? [], TotalCount = result.Data?.TotalCount ?? 0,
            Search = search, Page = page, Error = result.Success ? null : result.Message });
    }

    [HttpGet]
    public async Task<IActionResult> Create(CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        return View("Form", new FaqForm());
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(FaqForm form, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        if (!ModelState.IsValid) return View("Form", form);
        var result = await api.SendAsync<object>(HttpMethod.Post, "api/faq",
            new { form.Question, form.Answer, form.Category, form.IsActive }, cancellationToken);
        if (!result.Success) { ModelState.AddModelError("", result.Message); return View("Form", form); }
        TempData["Notice"] = "Đã tạo câu hỏi thường gặp.";
        return RedirectToAction(nameof(Index));
    }

    [HttpGet]
    public async Task<IActionResult> Edit(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<FaqItem>(HttpMethod.Get, $"api/faq/{id}", null, cancellationToken);
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null) { TempData["Notice"] = result.Message; return RedirectToAction(nameof(Index)); }
        return View("Form", new FaqForm { Id = result.Data.Id, Question = result.Data.Question,
            Answer = result.Data.Answer, Category = result.Data.Category ?? "", IsActive = result.Data.IsActive });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(FaqForm form, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        if (!form.Id.HasValue) return NotFound();
        if (!ModelState.IsValid) return View("Form", form);
        var result = await api.SendAsync<object>(HttpMethod.Put, $"api/faq/{form.Id}",
            new { form.Question, form.Answer, form.IsActive, IsDeleted = false }, cancellationToken);
        if (!result.Success) { ModelState.AddModelError("", result.Message); return View("Form", form); }
        TempData["Notice"] = "Đã cập nhật câu hỏi thường gặp.";
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Toggle(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Patch, $"api/faq/{id}/toggle-status", null, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã đổi trạng thái hiển thị." : result.Message;
        return RedirectToAction(nameof(Index));
    }
}
