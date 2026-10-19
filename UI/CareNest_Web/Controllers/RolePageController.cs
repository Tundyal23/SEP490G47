using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public abstract class RolePageController(AuthSessionService auth) : Controller
{
    protected AuthSessionService Auth => auth;
    protected async Task<IActionResult?> CheckRoleAsync(string role, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        if (session.User.Roles.Contains(role, StringComparer.OrdinalIgnoreCase)) return null;
        Response.StatusCode = StatusCodes.Status403Forbidden;
        return View("~/Views/Shared/AccessDenied.cshtml");
    }

    protected IActionResult ExpiredSession() => RedirectToAction("Login", "Auth");
}
