using CareNest_Web.Models;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class FaqController(CareNestApiClient api) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search, int page = 1, CancellationToken cancellationToken = default)
    {
        page = Math.Max(1, page);
        var result = await api.SendPublicAsync<FaqList>(HttpMethod.Get,
            $"api/faq/public?page={page}&pageSize=20&search={Uri.EscapeDataString(search ?? "")}", null, cancellationToken);
        return View(new FaqPage { Items = result.Data?.Items ?? [], TotalCount = result.Data?.TotalCount ?? 0,
            Search = search, Page = page, Error = result.Success ? null : result.Message });
    }
}
