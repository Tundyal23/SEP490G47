using CareNest_Web.Models.Moderator;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class ModeratorAccountsController(AuthSessionService auth, FamilyApiService api) : RolePageController(auth)
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search, string? role, int? status, int page = 1,
        CancellationToken cancellationToken = default)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        page = Math.Max(1, page);
        var path = $"api/account/moderator-view-account-list?page={page}&pageSize=10&search={Uri.EscapeDataString(search ?? "")}&role={Uri.EscapeDataString(role ?? "")}" +
            (status.HasValue ? $"&status={status}" : "");
        var result = await api.SendAsync<ModeratorAccountList>(HttpMethod.Get, path, null, cancellationToken);
        return View(new ModeratorAccountPage { Items = result.Data?.Items ?? [], TotalCount = result.Data?.TotalCount ?? 0,
            Page = page, Search = search, Role = role, Status = status, Error = result.Success ? null : result.Message });
    }

    [HttpGet]
    public async Task<IActionResult> Detail(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<ModeratorAccount>(HttpMethod.Get,
            $"api/account/moderator-view-account-detail/{id}", null, cancellationToken);
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null) { TempData["Notice"] = result.Message; return RedirectToAction(nameof(Index)); }
        return View(result.Data);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ChangeStatus(Guid id, int status, string reason, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Moderator", cancellationToken) is { } blocked) return blocked;
        if (status is not (1 or 4) || string.IsNullOrWhiteSpace(reason))
        { TempData["Notice"] = "Chọn trạng thái và nhập lý do."; return RedirectToAction(nameof(Detail), new { id }); }
        var result = await api.SendAsync<object>(HttpMethod.Patch,
            $"api/moderator/accounts/{id}/status", new { Status = status, Reason = reason }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã cập nhật trạng thái tài khoản." : result.Message;
        return RedirectToAction(nameof(Detail), new { id });
    }
}
