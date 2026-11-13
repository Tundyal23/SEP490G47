using CareNest_Web.Models;
using CareNest_Web.Models.Family;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class CareTasksController(AuthSessionService auth, FamilyApiService api) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(Guid? contractId, DateOnly? date, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        var family = session.User.Roles.Contains("Family", StringComparer.OrdinalIgnoreCase);
        if (!family && !session.User.Roles.Contains("Caregiver", StringComparer.OrdinalIgnoreCase))
            return View("~/Views/Shared/AccessDenied.cshtml");
        var selectedDate = date ?? DateOnly.FromDateTime(DateTime.Today);
        var page = new CareTaskPage { IsFamily = family, Date = selectedDate, ContractId = contractId };
        if (family)
        {
            var contracts = await api.SendAsync<List<CareTaskContract>>(HttpMethod.Get, "api/care-tasks/family/contracts", null, cancellationToken);
            page.Contracts = contracts.Data ?? [];
            page.ContractId ??= page.Contracts.FirstOrDefault()?.ContractId;
            if (page.ContractId.HasValue)
            {
                var result = await api.SendAsync<List<CareTaskOccurrence>>(HttpMethod.Get,
                    $"api/care-tasks/family/occurrences?contractId={page.ContractId}&date={selectedDate:yyyy-MM-dd}", null, cancellationToken);
                page.Items = result.Data ?? [];
                page.Error = result.Success ? null : result.Message;
            }
            else if (!contracts.Success) page.Error = contracts.Message;
        }
        else
        {
            var result = await api.SendAsync<List<CareTaskOccurrence>>(HttpMethod.Get,
                $"api/care-tasks/caregiver?fromDate={selectedDate:yyyy-MM-dd}&toDate={selectedDate:yyyy-MM-dd}", null, cancellationToken);
            page.Items = result.Data ?? [];
            page.Error = result.Success ? null : result.Message;
        }
        return View(page);
    }

    [HttpGet]
    public async Task<IActionResult> Create(CancellationToken cancellationToken)
    {
        if (await CheckFamilyAsync(cancellationToken) is { } blocked) return blocked;
        return View(await PopulateFormAsync(new CareTaskForm(), cancellationToken));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(CareTaskForm form, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAsync(cancellationToken) is { } blocked) return blocked;
        if (form.ContractId == Guid.Empty || form.ElderProfileId == Guid.Empty ||
            form.RepeatPattern is < 1 or > 3 || form.EndDate < form.StartDate ||
            form.ScheduledEndTime <= form.ScheduledStartTime)
            ModelState.AddModelError("", "Kiểm tra hợp đồng, người được chăm sóc, ngày và giờ thực hiện.");
        if (form.RepeatPattern == 3)
        {
            if (form.Weekdays.Length == 0 || form.Weekdays.Any(day => day is < 0 or > 6))
                ModelState.AddModelError("Weekdays", "Chọn ít nhất một ngày trong tuần.");
            else form.DaysOfWeekMask = (byte)form.Weekdays.Aggregate(0, (mask, day) => mask | (1 << day));
        }
        else form.DaysOfWeekMask = null;
        if (!ModelState.IsValid) return View(await PopulateFormAsync(form, cancellationToken));
        var result = await api.SendAsync<object>(HttpMethod.Post, "api/care-tasks/templates", new
        {
            form.ContractId, form.ElderProfileId, form.Title, form.Description, form.RepeatPattern,
            form.StartDate, form.EndDate, form.ScheduledStartTime, form.ScheduledEndTime,
            form.DaysOfWeekMask, TimeZoneId = "SE Asia Standard Time", form.ReminderOffsetMinutes
        }, cancellationToken);
        if (!result.Success) { ModelState.AddModelError("", result.Message); return View(await PopulateFormAsync(form, cancellationToken)); }
        TempData["Notice"] = "Đã tạo nhiệm vụ chăm sóc.";
        return RedirectToAction(nameof(Index), new { contractId = form.ContractId, date = form.StartDate });
    }

    [HttpGet]
    public async Task<IActionResult> Detail(Guid id, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        var result = await api.SendAsync<CareTaskOccurrence>(HttpMethod.Get,
            $"api/care-tasks/occurrences/{id}", null, cancellationToken);
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null) { TempData["Notice"] = result.Message; return RedirectToAction(nameof(Index)); }
        ViewData["IsCaregiver"] = session.User.Roles.Contains("Caregiver", StringComparer.OrdinalIgnoreCase);
        return View(result.Data);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Complete(Guid id, string? completionNote, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        if (!session.User.Roles.Contains("Caregiver", StringComparer.OrdinalIgnoreCase)) return Forbid();
        var result = await api.SendAsync<object>(HttpMethod.Post, $"api/care-tasks/occurrences/{id}/complete",
            new { CompletionNote = completionNote }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã hoàn thành nhiệm vụ." : result.Message;
        return RedirectToAction(nameof(Detail), new { id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UploadEvidence(Guid id, IFormFile? file, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        if (!session.User.Roles.Contains("Caregiver", StringComparer.OrdinalIgnoreCase)) return Forbid();
        if (file is null || file.Length == 0)
        { TempData["Notice"] = "Chọn ảnh hoặc video minh chứng."; return RedirectToAction(nameof(Detail), new { id }); }
        var result = await api.UploadCareTaskEvidenceAsync(id, file, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã tải minh chứng lên." : result.Message;
        return RedirectToAction(nameof(Detail), new { id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> DeleteEvidence(Guid id, Guid evidenceId, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        if (!session.User.Roles.Contains("Caregiver", StringComparer.OrdinalIgnoreCase)) return Forbid();
        var result = await api.SendAsync<object>(HttpMethod.Delete,
            $"api/care-tasks/occurrences/{id}/evidences/{evidenceId}", null, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã xóa minh chứng." : result.Message;
        return RedirectToAction(nameof(Detail), new { id });
    }

    private async Task<IActionResult?> CheckFamilyAsync(CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        return session.User.Roles.Contains("Family", StringComparer.OrdinalIgnoreCase) ? null : Forbid();
    }

    private async Task<CareTaskForm> PopulateFormAsync(CareTaskForm form, CancellationToken cancellationToken)
    {
        var contracts = await api.SendAsync<List<CareTaskContract>>(HttpMethod.Get, "api/care-tasks/family/contracts", null, cancellationToken);
        var elders = await api.SendAsync<List<ElderDto>>(HttpMethod.Get, "api/profile/elderly", null, cancellationToken);
        form.Contracts = contracts.Data ?? [];
        form.Elders = elders.Data ?? [];
        return form;
    }
}
