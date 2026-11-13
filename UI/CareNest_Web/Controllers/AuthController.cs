using CareNest_Web.Models.Auth;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class AuthController(CareNestApiClient api, AuthSessionService auth, FamilyApiService authenticatedApi) : Controller
{
    [HttpGet]
    public IActionResult Register() => View(new RegisterForm());

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Register(RegisterForm form, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(form);
        var result = await api.SendPublicAsync<object>(HttpMethod.Post, "api/auth/register",
            new { form.Email, form.Password, form.FirstName, form.LastName, form.PhoneNumber }, cancellationToken);
        if (!result.Success) { ModelState.AddModelError(string.Empty, result.Message); return View(form); }
        TempData["Notice"] = "Đăng ký thành công. Nhập mã OTP đã gửi đến email của bạn.";
        return RedirectToAction(nameof(VerifyEmail), new { email = form.Email });
    }

    [HttpGet]
    public IActionResult VerifyEmail(string? email) => View(new VerifyEmailForm { Email = email ?? string.Empty });

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> VerifyEmail(VerifyEmailForm form, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(form);
        var result = await api.SendPublicAsync<object>(HttpMethod.Post, "api/auth/verify-email", form, cancellationToken);
        if (!result.Success) { ModelState.AddModelError(string.Empty, result.Message); return View(form); }
        TempData["Notice"] = "Đã xác thực email. Đăng nhập để chọn vai trò.";
        return RedirectToAction(nameof(Login));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ResendVerify(string email, CancellationToken cancellationToken)
    {
        var result = await api.SendPublicAsync<object>(HttpMethod.Post, "api/auth/resend-verify", new { Email = email }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã gửi lại mã OTP." : result.Message;
        return RedirectToAction(nameof(VerifyEmail), new { email });
    }

    [HttpGet]
    public IActionResult ForgotPassword() => View(new ForgotPasswordForm());

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ForgotPassword(ForgotPasswordForm form, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(form);
        var result = await api.SendPublicAsync<object>(HttpMethod.Post, "api/auth/forgot-password", form, cancellationToken);
        if (!result.Success) { ModelState.AddModelError(string.Empty, result.Message); return View(form); }
        TempData["Notice"] = "Đã gửi mã đặt lại mật khẩu đến email của bạn.";
        return RedirectToAction(nameof(ResetPassword), new { email = form.Email });
    }

    [HttpGet]
    public IActionResult ResetPassword(string? email) => View(new ResetPasswordForm { Email = email ?? string.Empty });

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ResetPassword(ResetPasswordForm form, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(form);
        var result = await api.SendPublicAsync<object>(HttpMethod.Post, "api/auth/reset-password", form, cancellationToken);
        if (!result.Success) { ModelState.AddModelError(string.Empty, result.Message); return View(form); }
        TempData["Notice"] = "Đã đặt lại mật khẩu. Vui lòng đăng nhập.";
        return RedirectToAction(nameof(Login));
    }

    [HttpGet]
    public async Task<IActionResult> ChooseRole(CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction(nameof(Login));
        if (session.User.Roles.Count > 0) return RedirectForRole(session);
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ChooseRole(string role, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction(nameof(Login));
        if (role is not ("Family" or "Caregiver")) { ModelState.AddModelError(string.Empty, "Chọn Family hoặc Caregiver."); return View(); }
        var result = await authenticatedApi.SendAsync<WebSession>(HttpMethod.Post, "api/auth/set-role", new { Role = role }, cancellationToken);
        if (!result.Success || result.Data is null) { ModelState.AddModelError(string.Empty, result.Message); return View(); }
        auth.Save(result.Data);
        return RedirectForRole(result.Data);
    }

    [HttpGet]
    public IActionResult ChangePassword() => auth.Get() is null ? RedirectToAction(nameof(Login)) : View(new ChangePasswordForm());

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ChangePassword(ChangePasswordForm form, CancellationToken cancellationToken)
    {
        if (auth.Get() is null) return RedirectToAction(nameof(Login));
        if (!ModelState.IsValid) return View(form);
        var result = await authenticatedApi.SendAsync<object>(HttpMethod.Post, "api/auth/change-password", form, cancellationToken);
        if (!result.Success) { ModelState.AddModelError(string.Empty, result.Message); return View(form); }
        auth.Clear();
        TempData["Notice"] = "Đã đổi mật khẩu. Vui lòng đăng nhập lại bằng mật khẩu mới.";
        return RedirectToAction(nameof(Login));
    }

    [HttpGet]
    public IActionResult Login()
    {
        if (auth.Get() is not null) return RedirectToAction("Session", "Home");
        return View(new LoginForm());
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Login(LoginForm form, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(form);

        var result = await api.LoginAsync(form, cancellationToken);
        ViewBag.HttpStatus = result.StatusCode;
        ViewBag.DurationMs = result.DurationMs;
        if (!result.Success || result.Data is null)
        {
            ModelState.AddModelError(string.Empty, result.NeedsVerification
                ? "Email chưa được xác thực. Hãy xác thực email trước khi đăng nhập."
                : string.IsNullOrWhiteSpace(result.Message) ? "Đăng nhập thất bại." : result.Message);
            ModelState.Remove(nameof(LoginForm.Password));
            form.Password = string.Empty;
            return View(form);
        }

        auth.Save(result.Data);
        return RedirectForRole(result.Data);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Refresh(CancellationToken cancellationToken)
    {
        var session = auth.Get();
        if (session is null) return RedirectToAction(nameof(Login));
        var result = await api.RefreshAsync(session, cancellationToken);
        if (!result.Success || result.Data is null)
        {
            auth.Clear();
            TempData["Notice"] = "Không làm mới được phiên đăng nhập. Vui lòng đăng nhập lại.";
            return RedirectToAction(nameof(Login));
        }

        auth.Save(result.Data);
        TempData["Notice"] = "Đã làm mới phiên đăng nhập.";
        return RedirectToAction("Session", "Home");
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Logout(CancellationToken cancellationToken)
    {
        var session = auth.Get();
        var result = session is null ? null : await api.LogoutAsync(session, cancellationToken);
        auth.Clear();
        TempData["Notice"] = result is null || result.Success
            ? "Đã đăng xuất khỏi Web UI."
            : "Đã xóa phiên trên Web UI, nhưng Backend chưa xác nhận đăng xuất.";
        return RedirectToAction(nameof(Login));
    }

    private IActionResult RedirectForRole(WebSession session)
    {
        if (session.User.Roles.Contains("Family", StringComparer.OrdinalIgnoreCase))
            return RedirectToAction("Index", "Family");
        if (session.User.Roles.Contains("Caregiver", StringComparer.OrdinalIgnoreCase))
            return RedirectToAction("Index", "Caregiver");
        if (session.User.Roles.Contains("Moderator", StringComparer.OrdinalIgnoreCase))
            return RedirectToAction("Index", "Moderator");
        if (session.User.Roles.Contains("Admin", StringComparer.OrdinalIgnoreCase))
            return RedirectToAction("Index", "Staff", new { role = "Admin" });
        if (session.User.Roles.Contains("Manager", StringComparer.OrdinalIgnoreCase))
            return RedirectToAction("Index", "Staff", new { role = "Manager" });
        if (session.User.Roles.Contains("FinanceStaff", StringComparer.OrdinalIgnoreCase))
            return RedirectToAction("Index", "Staff", new { role = "FinanceStaff" });
        return RedirectToAction(nameof(ChooseRole));
    }
}
