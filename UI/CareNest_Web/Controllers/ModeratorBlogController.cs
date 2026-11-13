using CareNest_Web.Models;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class ModeratorBlogController(AuthSessionService auth, FamilyApiService api) : RolePageController(auth)
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search, int page = 1, CancellationToken cancellationToken = default)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        page = Math.Max(1, page);
        var result = await api.SendAsync<BlogList>(HttpMethod.Get,
            $"api/blog/moderator-view-blog-list?page={page}&pageSize=10&search={Uri.EscapeDataString(search ?? "")}", null, cancellationToken);
        return View(new ModeratorBlogPage { Items = result.Data?.Items ?? [], TotalCount = result.Data?.TotalCount ?? 0,
            Page = page, Search = search, Error = result.Success ? null : result.Message });
    }

    [HttpGet]
    public async Task<IActionResult> Create(CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        return View("Form", await AddCategoriesAsync(new BlogEditorPage(), cancellationToken));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(BlogEditorPage form, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        if (!Valid(form)) return View("Form", await AddCategoriesAsync(form, cancellationToken));
        var result = await api.SendAsync<object>(HttpMethod.Post, "api/blog/moderator-create-blog",
            Body(form), cancellationToken);
        if (!result.Success) { form.Error = result.Message; return View("Form", await AddCategoriesAsync(form, cancellationToken)); }
        TempData["Notice"] = "Đã tạo bài viết.";
        return RedirectToAction(nameof(Index));
    }

    [HttpGet]
    public async Task<IActionResult> Edit(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<BlogItem>(HttpMethod.Get,
            $"api/blog/moderator-view-blog-detail/{id}", null, cancellationToken);
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null) { TempData["Notice"] = result.Message; return RedirectToAction(nameof(Index)); }
        var item = result.Data;
        return View("Form", await AddCategoriesAsync(new BlogEditorPage { Id = item.Id, Title = item.Title,
            Slug = item.Slug, Summary = item.Summary, Content = item.Content,
            ThumbnailUrl = item.ThumbnailUrl, CategoryId = item.CategoryId, Status = item.Status }, cancellationToken));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(BlogEditorPage form, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        if (!form.Id.HasValue) return NotFound();
        if (!Valid(form)) return View("Form", await AddCategoriesAsync(form, cancellationToken));
        var result = await api.SendAsync<object>(HttpMethod.Put,
            $"api/blog/moderator-update-blog/{form.Id}", Body(form), cancellationToken);
        if (!result.Success) { form.Error = result.Message; return View("Form", await AddCategoriesAsync(form, cancellationToken)); }
        TempData["Notice"] = "Đã cập nhật bài viết.";
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Toggle(Guid id, bool activate, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Put,
            $"api/blog/moderator-toggle-blog-status/{id}?activate={activate.ToString().ToLowerInvariant()}", null, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã cập nhật trạng thái bài viết." : result.Message;
        return RedirectToAction(nameof(Index));
    }

    private static object Body(BlogEditorPage form) => new
    {
        form.Title, form.Slug, form.Content, form.Summary, form.ThumbnailUrl, form.CategoryId, form.Status
    };

    private static bool Valid(BlogEditorPage form) => !string.IsNullOrWhiteSpace(form.Title) &&
        !string.IsNullOrWhiteSpace(form.Slug) && !string.IsNullOrWhiteSpace(form.Content) && form.Status is 0 or 1;

    private async Task<BlogEditorPage> AddCategoriesAsync(BlogEditorPage form, CancellationToken cancellationToken)
    {
        var result = await api.SendAsync<List<BlogCategoryOption>>(HttpMethod.Get,
            "api/blog/categories", null, cancellationToken);
        form.Categories = result.Data ?? [];
        form.Error ??= result.Success ? null : result.Message;
        return form;
    }
}
