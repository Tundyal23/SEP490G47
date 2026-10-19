using CareNest_Web.Models.Caregiver;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class CaregiverController(AuthSessionService auth, FamilyApiService api) : RolePageController(auth)
{
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ReportRequest(Guid id, string reason, string? evidence,
        CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        if (string.IsNullOrWhiteSpace(reason) || reason.Trim().Length is < 5 or > 500)
        {
            TempData["Notice"] = "Lý do báo cáo phải từ 5 đến 500 ký tự.";
            return RedirectToAction(nameof(Request), new { id });
        }
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/reports/care-requests/{id}", new { Reason = reason.Trim(), Evidence = evidence }, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã gửi báo cáo cho Moderator." : result.Message;
        return RedirectToAction(nameof(Request), new { id });
    }

    [HttpGet]
    public async Task<IActionResult> Verifications(CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var requests = await api.SendAsync<List<VerificationRequest>>(HttpMethod.Get,
            "api/caregiver-verifications/me", null, cancellationToken);
        var profile = await api.SendAsync<CaregiverProfile>(HttpMethod.Get, "api/profile", null, cancellationToken);
        if (requests.StatusCode == 401 || profile.StatusCode == 401) return ExpiredSession();
        return View(new CaregiverVerificationPage
        {
            Requests = requests.Data ?? [], Certificates = profile.Data?.Certificates ?? [],
            Error = !requests.Success ? requests.Message : !profile.Success ? profile.Message : null
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CreateVerification(int requestType, Guid? certificateId,
        CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        if (requestType is not (1 or 2) || requestType == 2 && !certificateId.HasValue)
        {
            TempData["Notice"] = "Chọn loại xác minh và chứng chỉ hợp lệ.";
            return RedirectToAction(nameof(Verifications));
        }
        var path = requestType == 1 ? "api/caregiver-verifications/identity/draft" :
            "api/caregiver-verifications/certificate/draft";
        var body = requestType == 1 ? null : (object)new { CaregiverCertificateId = certificateId };
        var result = await api.SendAsync<object>(HttpMethod.Post, path, body, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã tạo hồ sơ xác minh. Tải giấy tờ rồi gửi duyệt." : result.Message;
        return RedirectToAction(nameof(Verifications));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UploadVerificationDocument(Guid id, IFormFile? file,
        int documentType, DateTime? expiryDate, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        if (file is null || file.Length == 0 || file.Length > 10 * 1024 * 1024 || documentType is < 1 or > 4)
        {
            TempData["Notice"] = "Chọn tài liệu hợp lệ, tối đa 10 MB.";
            return RedirectToAction(nameof(Verifications));
        }
        var result = await api.UploadVerificationDocumentAsync(id, file, documentType, expiryDate, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã tải tài liệu xác minh." : result.Message;
        return RedirectToAction(nameof(Verifications));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> SubmitVerification(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/caregiver-verifications/{id}/submit", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã gửi yêu cầu xác minh cho Moderator." : result.Message;
        return RedirectToAction(nameof(Verifications));
    }

    [HttpGet]
    public async Task<IActionResult> Profile(CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<CaregiverProfile>(HttpMethod.Get, "api/profile", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success || result.Data is null)
        {
            TempData["Notice"] = result.Message;
            return RedirectToAction(nameof(Index));
        }
        return View(result.Data);
    }

    [HttpGet]
    public async Task<IActionResult> EditProfile(CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<CaregiverProfile>(HttpMethod.Get, "api/profile", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success || result.Data is null)
        {
            TempData["Notice"] = result.Message;
            return RedirectToAction(nameof(Profile));
        }
        return View(CaregiverProfileForm.From(result.Data));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> EditProfile(CaregiverProfileForm form, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        if (!ModelState.IsValid) return View(form);
        var result = await api.SendAsync<object>(HttpMethod.Put, "api/profile", form, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success)
        {
            ModelState.AddModelError(string.Empty, result.Message);
            return View(form);
        }
        TempData["Notice"] = "Đã cập nhật hồ sơ Caregiver.";
        return RedirectToAction(nameof(Profile));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UploadAvatar(IFormFile? file, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        if (file is null || file.Length == 0 || file.Length > 5 * 1024 * 1024 ||
            !new[] { "image/jpeg", "image/png" }.Contains(file.ContentType, StringComparer.OrdinalIgnoreCase))
        {
            TempData["Notice"] = "Chọn ảnh JPG hoặc PNG tối đa 5 MB.";
            return RedirectToAction(nameof(Profile));
        }
        var result = await api.UploadAvatarAsync(file, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã cập nhật ảnh đại diện." : result.Message;
        return RedirectToAction(nameof(Profile));
    }

    [HttpGet]
    public async Task<IActionResult> Skills(CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var profile = await api.SendAsync<CaregiverProfile>(HttpMethod.Get, "api/profile", null, cancellationToken);
        var options = await api.SendAsync<List<CaregiverSkillOption>>(HttpMethod.Get, "api/onboarding/skills", null, cancellationToken);
        if (profile.StatusCode == 401 || options.StatusCode == 401) return ExpiredSession();
        ViewData["ApiError"] = !options.Success ? options.Message : !profile.Success ? profile.Message : null;
        var selected = profile.Data?.Skills ?? [];
        return View(new CaregiverSkillsForm { Skills = (options.Data ?? []).Select(skill => new CaregiverSkillOption
        {
            SkillId = skill.SkillId, SkillName = skill.SkillName, Category = skill.Category,
            Selected = selected.Any(item => item.SkillId == skill.SkillId),
            ProficiencyLevel = selected.FirstOrDefault(item => item.SkillId == skill.SkillId)?.ProficiencyLevel
        }).ToList() });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Skills(CaregiverSkillsForm form, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var payload = new { Skills = form.Skills.Where(skill => skill.Selected).Select(skill => new
        {
            skill.SkillId, skill.ProficiencyLevel
        }).ToList() };
        var result = await api.SendAsync<object>(HttpMethod.Put, "api/onboarding/caregiver/skills", payload, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã cập nhật kỹ năng." : result.Message;
        return RedirectToAction(nameof(Skills));
    }

    [HttpGet]
    public async Task<IActionResult> Schedule(CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<CaregiverProfile>(HttpMethod.Get, "api/profile", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        ViewData["ApiError"] = result.Success ? null : result.Message;
        var slots = result.Data?.Availabilities ?? [];
        return View(new CaregiverScheduleForm { Availability = Enumerable.Range(0, 7).Select(day => new DayAvailabilityForm
        {
            DayOfWeek = day,
            Morning = slots.Any(slot => slot.DayOfWeek == day && slot.TimeSlot == 0 && slot.IsAvailable),
            Afternoon = slots.Any(slot => slot.DayOfWeek == day && slot.TimeSlot == 1 && slot.IsAvailable),
            Evening = slots.Any(slot => slot.DayOfWeek == day && slot.TimeSlot == 2 && slot.IsAvailable),
            Night = slots.Any(slot => slot.DayOfWeek == day && slot.TimeSlot == 3 && slot.IsAvailable)
        }).ToList() });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Schedule(CaregiverScheduleForm form, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Put, "api/onboarding/caregiver/availability", form, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã cập nhật lịch làm việc." : result.Message;
        return RedirectToAction(nameof(Schedule));
    }

    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<CaregiverDashboard>(HttpMethod.Get, "api/caregiver/dashboard", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        ViewData["ApiError"] = result.Success ? null : result.Message;
        return View(result.Data ?? new CaregiverDashboard());
    }

    [HttpGet]
    public async Task<IActionResult> Discover(string? search, string? city, int page = 1,
        CancellationToken cancellationToken = default)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        page = Math.Max(page, 1);
        var query = $"?page={page}&pageSize=12&search={Uri.EscapeDataString(search?.Trim() ?? "")}&city={Uri.EscapeDataString(city?.Trim() ?? "")}";
        var result = await api.SendAsync<DiscoveryResponse>(HttpMethod.Get, "api/caregiver/care-requests" + query, null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        return View("Requests", new CareRequestDiscoveryPage
        {
            Items = result.Data?.Items ?? [], Page = page, TotalPages = result.Data?.TotalPages ?? 0,
            TotalCount = result.Data?.TotalCount ?? 0, Search = search, City = city,
            Error = result.Success ? null : result.Message
        });
    }

    [HttpGet]
    public async Task<IActionResult> Favorites(int page = 1, CancellationToken cancellationToken = default)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        page = Math.Max(page, 1);
        var result = await api.SendAsync<DiscoveryResponse>(HttpMethod.Get,
            $"api/caregiver/care-requests/favorites?page={page}&pageSize=12", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        ViewData["Favorites"] = true;
        return View("Requests", new CareRequestDiscoveryPage
        {
            Items = result.Data?.Items ?? [], Page = page, TotalPages = result.Data?.TotalPages ?? 0,
            TotalCount = result.Data?.TotalCount ?? 0, Error = result.Success ? null : result.Message
        });
    }

    [HttpGet]
    public new async Task<IActionResult> Request(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<DiscoverCareRequest>(HttpMethod.Get,
            $"api/caregiver/care-requests/{id}", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null)
        {
            TempData["Notice"] = result.Message;
            return RedirectToAction(nameof(Discover));
        }
        return View(result.Data);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Apply(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Post, $"api/care-requests/{id}/apply", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã gửi đơn ứng tuyển." : result.Message;
        return RedirectToAction(nameof(Request), new { id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ToggleFavorite(Guid id, string? source, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/caregiver/care-requests/{id}/favorite/toggle", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Message;
        return source == "favorites" ? RedirectToAction(nameof(Favorites)) :
            source == "discover" ? RedirectToAction(nameof(Discover)) : RedirectToAction(nameof(Request), new { id });
    }

    [HttpGet]
    public async Task<IActionResult> Applications(CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<List<CaregiverApplication>>(HttpMethod.Get,
            "api/care-applications/me?page=1&pageSize=50", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        ViewData["ApiError"] = result.Success ? null : result.Message;
        return View(result.Data ?? []);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Withdraw(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckRoleAsync("Caregiver", cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Post,
            $"api/care-applications/{id}/withdraw", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã rút đơn ứng tuyển." : result.Message;
        return RedirectToAction(nameof(Applications));
    }
}
