using System.Diagnostics;
using CareNest_Web.Models;
using CareNest_Web.Models.Family;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class HomeController(CareNestApiClient api, AuthSessionService auth) : Controller
{
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var database = await api.CheckDatabaseAsync(cancellationToken);
        var caregivers = await api.SendPublicAsync<CaregiverSearchResponse>(HttpMethod.Get,
            "api/caregivers?page=1&pageSize=3", null, cancellationToken);
        var faqs = await api.SendPublicAsync<FaqList>(HttpMethod.Get,
            "api/faq/public?page=1&pageSize=4", null, cancellationToken);
        return View(new SystemStatusViewModel { ApiBaseUrl = api.BaseUrl, Database = database,
            Caregivers = caregivers.Data?.Items ?? [], Faqs = faqs.Data?.Items ?? [] });
    }

    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public async Task<IActionResult> Session(CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");

        var profile = await api.GetProfileAsync(session, cancellationToken);
        if (profile.StatusCode == StatusCodes.Status401Unauthorized)
        {
            session = await auth.RefreshAsync(session, cancellationToken);
            if (session is null) return RedirectToAction("Login", "Auth");
            profile = await api.GetProfileAsync(session, cancellationToken);
            if (profile.StatusCode == StatusCodes.Status401Unauthorized)
            {
                auth.Clear();
                return RedirectToAction("Login", "Auth");
            }
        }

        return View(new SessionViewModel
        {
            User = session.User,
            ExpiresAt = session.ExpiresAt,
            ProfileCheck = profile
        });
    }

    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Error() => View(new ErrorViewModel
    {
        RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier
    });
}
