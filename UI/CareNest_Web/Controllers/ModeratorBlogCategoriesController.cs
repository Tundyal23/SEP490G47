using CareNest_Web.Models;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class ModeratorBlogCategoriesController(AuthSessionService auth, FamilyApiService api) : RolePageController(auth)
{
    [HttpGet]
    public async Task<IActionResult> Index(int page = 1, CancellationToken cancellationToken = default)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        page = Math.Max(1, page);
        var result = await api.SendAsync<BlogCategoryList>(HttpMethod.Get,
            $"api/blogcategory/moderator-view-blog-category-list?page={page}&pageSize=10", null, cancellationToken);
        return View(new BlogCategoryPage { Items = result.Data?.Items ?? [], TotalCount = result.Data?.TotalCount ?? 0,
            Page = page, Error = result.Success ? null : result.Message });
    }

    [HttpGet]
    public async Task<IActionResult> Create(CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        return View("Form", new BlogCategoryForm());
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(BlogCategoryForm form, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        if (string.IsNullOrWhiteSpace(form.Name) || string.IsNullOrWhiteSpace(form.Slug))
        { form.Error = "Nhập tên và đường dẫn danh mục."; return View("Form", form); }
        var result = await api.SendAsync<object>(HttpMethod.Post,
            "api/blogcategory/moderator-create-blog-category", new { form.Name, form.Slug }, cancellationToken);
        if (!result.Success) { form.Error = result.Message; return View("Form", form); }
        TempData["Notice"] = "Đã tạo danh mục bài viết.";
        return RedirectToAction(nameof(Index));
    }

    [HttpGet]
    public async Task<IActionResult> Edit(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<BlogCategoryItem>(HttpMethod.Get,
            $"api/blogcategory/moderator-view-blog-category-detail/{id}", null, cancellationToken);
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null) { TempData["Notice"] = result.Message; return RedirectToAction(nameof(Index)); }
        return View("Form", new BlogCategoryForm { Id = id, Name = result.Data.Name, Slug = result.Data.Slug });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(BlogCategoryForm form, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        if (!form.Id.HasValue) return NotFound();
        if (string.IsNullOrWhiteSpace(form.Name) || string.IsNullOrWhiteSpace(form.Slug))
        { form.Error = "Nhập tên và đường dẫn danh mục."; return View("Form", form); }
        var result = await api.SendAsync<object>(HttpMethod.Put,
            $"api/blogcategory/moderator-update-blog-category/{form.Id}",
            new { form.Name, form.Slug }, cancellationToken);
        if (!result.Success) { form.Error = result.Message; return View("Form", form); }
        TempData["Notice"] = "Đã cập nhật danh mục.";
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Toggle(Guid id, bool activate, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Put,
            $"api/blogcategory/moderator-toggle-status/{id}?activate={activate.ToString().ToLowerInvariant()}", null, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã cập nhật trạng thái danh mục." : result.Message;
        return RedirectToAction(nameof(Index));
    }
}
