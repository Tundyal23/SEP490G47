using CareNest_Web.Models;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class BlogController(CareNestApiClient api) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search, int page = 1, CancellationToken cancellationToken = default)
    {
        page = Math.Max(1, page);
        var result = await api.SendPublicAsync<BlogList>(HttpMethod.Get,
            $"api/blog?page={page}&pageSize=9&search={Uri.EscapeDataString(search ?? "")}", null, cancellationToken);
        return View(new BlogPage { Items = result.Data?.Items ?? [], TotalCount = result.Data?.TotalCount ?? 0,
            Page = page, Search = search, Error = result.Success ? null : result.Message });
    }

    [HttpGet]
    public async Task<IActionResult> Detail(string slug, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(slug)) return NotFound();
        var result = await api.SendPublicAsync<BlogItem>(HttpMethod.Get,
            $"api/blog/by-slug/{Uri.EscapeDataString(slug)}", null, cancellationToken);
        return result.Success && result.Data is not null ? View(result.Data) : NotFound();
    }
}
