using CareNest_Web.Models.Family;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class FamilyController(AuthSessionService auth, FamilyApiService api) : FamilyPageController(auth)
{
    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var profile = await api.SendAsync<FamilyProfileDto>(HttpMethod.Get, "api/profile", null, cancellationToken);
        if (profile.StatusCode == 401) return ExpiredSession();
        if (!profile.Success || profile.Data is null)
            return View(new FamilyHomeViewModel { Error = profile.Message });

        var elders = await api.SendAsync<List<ElderDto>>(HttpMethod.Get, "api/profile/elderly", null, cancellationToken);
        return View(new FamilyHomeViewModel
        {
            Profile = profile.Data,
            Elders = elders.Data ?? [],
            Error = elders.Success ? null : elders.Message
        });
    }

    [HttpGet]
    public async Task<IActionResult> Edit(CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<FamilyProfileDto>(HttpMethod.Get, "api/profile", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success || result.Data is null)
            return RedirectWithError(nameof(Index), result.Message);
        return View(FamilyProfileForm.From(result.Data));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UploadAvatar(IFormFile? file, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        if (file is null || file.Length == 0)
        {
            TempData["Notice"] = "Vui lòng chọn ảnh đại diện.";
            return RedirectToAction(nameof(Index));
        }
        if (file.Length > 5 * 1024 * 1024 ||
            !new[] { "image/jpeg", "image/png" }.Contains(file.ContentType, StringComparer.OrdinalIgnoreCase))
        {
            TempData["Notice"] = "Chỉ nhận ảnh JPG hoặc PNG tối đa 5 MB.";
            return RedirectToAction(nameof(Index));
        }
        var result = await api.UploadAvatarAsync(file, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã cập nhật ảnh đại diện." : result.Message;
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(FamilyProfileForm form, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        if (!ModelState.IsValid) return View(form);
        var result = await api.SendAsync<FamilyProfileDto>(HttpMethod.Put, "api/profile", form, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success)
        {
            ModelState.AddModelError(string.Empty, result.Message);
            return View(form);
        }
        TempData["Notice"] = "Đã cập nhật thông tin cá nhân.";
        return RedirectToAction(nameof(Index));
    }

    [HttpGet]
    public async Task<IActionResult> Setup(CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<FamilyProfileDto>(HttpMethod.Get, "api/profile", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success || result.Data is null)
            return RedirectWithError(nameof(Index), result.Message);
        return View(new FamilySetupForm
        {
            FamilyDescription = result.Data.FamilyDescription ?? string.Empty,
            NumberOfElders = result.Data.NumberOfElders
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Setup(FamilySetupForm form, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        if (!ModelState.IsValid) return View(form);
        var result = await api.SendAsync<object>(HttpMethod.Put, "api/onboarding/family/profile", form, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success)
        {
            ModelState.AddModelError(string.Empty, result.Message);
            return View(form);
        }
        TempData["Notice"] = "Đã lưu hồ sơ gia đình. Bạn có thể thêm người cao tuổi.";
        return RedirectToAction(nameof(Elders));
    }

    [HttpGet]
    public async Task<IActionResult> Elders(CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<List<ElderDto>>(HttpMethod.Get, "api/profile/elderly", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success) ViewData["ApiError"] = result.Message;
        return View(result.Data ?? []);
    }

    [HttpGet]
    public async Task<IActionResult> CreateElder(CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        return View("ElderForm", new ElderForm());
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CreateElder(ElderForm form, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        if (!ModelState.IsValid) return View("ElderForm", form);
        var result = await api.SendAsync<ElderDto>(HttpMethod.Post, "api/profile/elderly", form, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success)
        {
            ModelState.AddModelError(string.Empty, result.Message);
            return View("ElderForm", form);
        }
        TempData["Notice"] = "Đã thêm hồ sơ người cao tuổi.";
        return RedirectToAction(nameof(Elders));
    }

    [HttpGet]
    public async Task<IActionResult> EditElder(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<List<ElderDto>>(HttpMethod.Get, "api/profile/elderly", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success || result.Data is null)
            return RedirectWithError(nameof(Elders), result.Message);
        var elder = result.Data.FirstOrDefault(item => item.Id == id);
        if (elder is null) return NotFound();
        ViewData["ElderId"] = id;
        return View("ElderForm", ElderForm.From(elder));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> EditElder(Guid id, ElderForm form, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        ViewData["ElderId"] = id;
        if (!ModelState.IsValid) return View("ElderForm", form);
        var result = await api.SendAsync<ElderDto>(HttpMethod.Put, $"api/profile/elderly/{id}", form, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        if (!result.Success)
        {
            ModelState.AddModelError(string.Empty, result.Message);
            return View("ElderForm", form);
        }
        TempData["Notice"] = "Đã cập nhật hồ sơ người cao tuổi.";
        return RedirectToAction(nameof(Elders));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> DeleteElder(Guid id, CancellationToken cancellationToken)
    {
        if (await CheckFamilyAccessAsync(cancellationToken) is { } blocked) return blocked;
        var result = await api.SendAsync<object>(HttpMethod.Delete, $"api/profile/elderly/{id}", null, cancellationToken);
        if (result.StatusCode == 401) return ExpiredSession();
        TempData["Notice"] = result.Success ? "Đã xóa hồ sơ người cao tuổi." : result.Message;
        return RedirectToAction(nameof(Elders));
    }

    private IActionResult RedirectWithError(string action, string message)
    {
        TempData["Notice"] = string.IsNullOrWhiteSpace(message) ? "Không tải được dữ liệu từ API." : message;
        return RedirectToAction(action);
    }
}
