using CareNest_Web.Models.Family;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class CareRequestsController(AuthSessionService auth, FamilyApiService api) : FamilyPageController(auth)
{
    [HttpGet]
    public async Task<IActionResult> Applications(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<FamilyApplicationsPage>(HttpMethod.Get,
            $"api/care-requests/{id}/applications", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success || result.Data is null)
        {
            TempData["Notice"] = result.Message;
            return RedirectToAction(nameof(Detail), new { id });
        }
        return View(result.Data);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ReviewApplication(Guid id, Guid requestId, int action,
        string? rejectionReason, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        if (action is not (1 or 2))
        {
            TempData["Notice"] = "Lựa chọn duyệt đơn không hợp lệ.";
            return RedirectToAction(nameof(Applications), new { id = requestId });
        }
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/care-applications/{id}/review", new { Action = action, RejectionReason = rejectionReason }, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã xử lý đơn ứng tuyển." : result.Message;
        return RedirectToAction(nameof(Applications), new { id = requestId });
    }

    [HttpGet]
    public async Task<IActionResult> Index(string? search, string? filter, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<List<CareRequestDto>>(HttpMethod.Get, "api/care-requests/my", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        var all = result.Data ?? [];
        var items = all.AsEnumerable();
        if (!string.IsNullOrWhiteSpace(search))
            items = items.Where(item => item.Title.Contains(search, StringComparison.OrdinalIgnoreCase)
                || item.Description.Contains(search, StringComparison.OrdinalIgnoreCase)
                || (item.City?.Contains(search, StringComparison.OrdinalIgnoreCase) ?? false));
        items = filter switch
        {
            "pending" => items.Where(item => item.ModerationStatus == 0),
            "approved" => items.Where(item => item.ModerationStatus == 2),
            "rejected" => items.Where(item => item.ModerationStatus == 1),
            "hidden" => items.Where(item => item.Status == 2),
            _ => items
        };
        return View(new CareRequestListViewModel
        {
            Items = items.OrderByDescending(item => item.CreatedAt).ToList(),
            Error = result.Success ? null : result.Message,
            Search = search,
            Filter = filter,
            TotalCount = all.Count,
            PendingCount = all.Count(item => item.ModerationStatus == 0),
            ApprovedCount = all.Count(item => item.ModerationStatus == 2)
        });
    }

    [HttpGet]
    public async Task<IActionResult> Create(CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var form = new CareRequestForm();
        var error = await HydrateOptionsAsync(form, cancellationToken);
        if (error is not null) return View("Prerequisite", error);
        return View("Form", form);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(CareRequestForm form, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var error = await HydrateOptionsAsync(form, cancellationToken);
        if (error is not null) return View("Prerequisite", error);
        if (!form.Elders.Any(elder => elder.Id == form.ElderProfileId))
            ModelState.AddModelError(nameof(form.ElderProfileId), "Chọn người cao tuổi thuộc hồ sơ gia đình.");
        if (!ModelState.IsValid) return View("Form", form);

        var result = await api.SendAsync<CreatedCareRequestDto>(HttpMethod.Post,
            "api/care-requests", form.ToPayload(), cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success || result.Data is null)
        {
            AddApiError(result.Message, result.StatusCode, result.DurationMs);
            return View("Form", form);
        }
        TempData["Notice"] = "Đã tạo yêu cầu chăm sóc. Yêu cầu đang chờ Moderator duyệt.";
        return RedirectToAction(nameof(Detail), new { id = result.Data.Id });
    }

    [HttpGet]
    public async Task<IActionResult> Detail(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<CareRequestDto>(HttpMethod.Get, $"api/care-requests/{id}", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null)
        {
            TempData["Notice"] = result.Message;
            return RedirectToAction(nameof(Index));
        }
        var elders = await api.SendAsync<List<ElderDto>>(HttpMethod.Get, "api/profile/elderly", null, cancellationToken);
        var elder = elders.Data?.FirstOrDefault(item => item.Id == result.Data.ElderProfileId);
        ViewData["ElderName"] = elder?.Characteristic;
        return View(result.Data);
    }

    [HttpGet]
    public async Task<IActionResult> Edit(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var detail = await api.SendAsync<CareRequestDto>(HttpMethod.Get, $"api/care-requests/{id}", null, cancellationToken);
        if (detail.StatusCode == 401) return ExpiredSession();
        if (detail.StatusCode == 404) return NotFound();
        if (!detail.Success || detail.Data is null)
            return View("Prerequisite", detail.Message);

        var form = FromDetail(detail.Data);
        var error = await HydrateOptionsAsync(form, cancellationToken);
        if (error is not null) return View("Prerequisite", error);
        ViewData["CareRequestId"] = id;
        return View("Form", form);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(Guid id, CareRequestForm form, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        ViewData["CareRequestId"] = id;
        var error = await HydrateOptionsAsync(form, cancellationToken);
        if (error is not null) return View("Prerequisite", error);
        if (!form.Elders.Any(elder => elder.Id == form.ElderProfileId))
            ModelState.AddModelError(nameof(form.ElderProfileId), "Chọn người cao tuổi thuộc hồ sơ gia đình.");
        if (!ModelState.IsValid) return View("Form", form);

        var result = await api.SendAsync<object>(HttpMethod.Put, $"api/care-requests/{id}",
            form.ToPayload(), cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success)
        {
            AddApiError(result.Message, result.StatusCode, result.DurationMs);
            return View("Form", form);
        }
        TempData["Notice"] = "Đã cập nhật yêu cầu. Yêu cầu cần Moderator duyệt lại.";
        return RedirectToAction(nameof(Detail), new { id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Delete, $"api/care-requests/{id}", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã xóa yêu cầu chăm sóc." : result.Message;
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ToggleVisibility(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/care-requests/{id}/toggle-visibility", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? result.Message : $"Không đổi được trạng thái: {result.Message}";
        return RedirectToAction(nameof(Detail), new { id });
    }

    private async Task<string?> HydrateOptionsAsync(CareRequestForm form, CancellationToken cancellationToken)
    {
        var result = await api.SendAsync<CareRequestPrefillDto>(HttpMethod.Get,
            "api/care-requests/prefill", null, cancellationToken);
        if (!result.Success || result.Data is null)
            return string.IsNullOrWhiteSpace(result.Message) ? "Không tải được dữ liệu tạo yêu cầu." : result.Message;

        form.Elders = result.Data.Elders;
        var selectedSkills = form.Skills.GroupBy(skill => skill.SkillId)
            .ToDictionary(group => group.Key, group => group.First());
        form.Skills = result.Data.Skills.Select(option =>
        {
            selectedSkills.TryGetValue(option.Id, out var previous);
            return new SkillSelection
            {
                SkillId = option.Id, Name = option.Name, Category = option.Category,
                Selected = previous?.Selected ?? false,
                IsRequired = previous?.IsRequired ?? true,
                MinProficiencyLevel = previous?.MinProficiencyLevel
            };
        }).ToList();

        var selectedSlots = form.Schedule.GroupBy(slot => (slot.DayOfWeek, slot.TimeSlot))
            .ToDictionary(group => group.Key, group => group.First());
        form.Schedule = (from day in Enumerable.Range(0, 7)
                         from time in Enumerable.Range(0, 4)
                         select new ScheduleSelection
                         {
                             DayOfWeek = day, TimeSlot = time,
                             Selected = selectedSlots.TryGetValue((day, time), out var previous) && previous.Selected,
                             IsRequired = selectedSlots.TryGetValue((day, time), out var existing) ? existing.IsRequired : true
                         }).ToList();
        return null;
    }

    private static CareRequestForm FromDetail(CareRequestDto detail) => new()
    {
        Title = detail.Title, Description = detail.Description, CareType = detail.CareType,
        RateMin = detail.RateMin, RateMax = detail.RateMax, RateType = detail.RateType,
        RateNegotiable = detail.RateNegotiable, NumberOfElders = detail.NumberOfElders,
        ElderProfileId = detail.ElderProfileId ?? Guid.Empty,
        Location = detail.Location, City = detail.City, District = detail.District,
        Latitude = detail.Latitude, Longitude = detail.Longitude,
        MinCaregiverAge = detail.MinCaregiverAge, MaxCaregiverAge = detail.MaxCaregiverAge,
        Status = detail.Status == 2 ? 2 : 1,
        Skills = detail.Requirements.Select(item => new SkillSelection
        {
            SkillId = item.SkillId, Selected = true, IsRequired = item.IsRequired,
            MinProficiencyLevel = item.MinProficiencyLevel
        }).ToList(),
        Schedule = detail.ScheduleSlots.Select(item => new ScheduleSelection
        {
            DayOfWeek = item.DayOfWeek, TimeSlot = item.TimeSlot,
            Selected = true, IsRequired = item.IsRequired
        }).ToList()
    };

    private void AddApiError(string message, int? statusCode, long durationMs)
    {
        ModelState.AddModelError(string.Empty, string.IsNullOrWhiteSpace(message) ? "API không xử lý được yêu cầu." : message);
        ViewData["ApiStatus"] = statusCode;
        ViewData["DurationMs"] = durationMs;
    }
}
