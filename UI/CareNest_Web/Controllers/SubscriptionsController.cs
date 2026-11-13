using CareNest_Web.Models;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class SubscriptionsController(AuthSessionService auth, FamilyApiService api,
    CareNestApiClient publicApi) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var plansResult = await publicApi.SendPublicAsync<List<SubscriptionPlan>>(HttpMethod.Get,
            "plans", null, cancellationToken);
        var session = await auth.GetValidAsync(cancellationToken);
        var role = session?.User.Roles.FirstOrDefault(item => item is "Family" or "Caregiver");
        var page = new SubscriptionPage { Plans = plansResult.Data ?? [], Role = role,
            Error = plansResult.Success ? null : plansResult.Message };
        if (session is not null)
        {
            var current = await api.SendAsync<SubscriptionCurrent>(HttpMethod.Get, "me", null, cancellationToken);
            var history = await api.SendAsync<List<SubscriptionCurrent>>(HttpMethod.Get, "history", null, cancellationToken);
            var transactions = await api.SendAsync<List<SubscriptionTransaction>>(HttpMethod.Get, "transactions", null, cancellationToken);
            page.Current = current.Data;
            page.History = history.Data ?? [];
            page.Transactions = transactions.Data ?? [];
            page.Error ??= !current.Success ? current.Message : !history.Success ? history.Message :
                !transactions.Success ? transactions.Message : null;
        }
        return View(page);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CreatePayment(Guid planId, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return RedirectToAction("Login", "Auth");
        if (planId == Guid.Empty) return RedirectToAction(nameof(Index));
        var result = await api.SendAsync<SubscriptionPaymentSession>(HttpMethod.Post,
            "create-payment", new { SubscriptionPlanId = planId }, cancellationToken);
        if (!result.Success || result.Data is null)
        { TempData["Notice"] = result.Message; return RedirectToAction(nameof(Index)); }
        return View("Payment", result.Data);
    }

    [HttpGet]
    public async Task<IActionResult> PaymentStatus(Guid id, CancellationToken cancellationToken)
    {
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        var result = await api.SendAsync<SubscriptionPaymentStatus>(HttpMethod.Get,
            $"payment-status/{id}", null, cancellationToken);
        if (result.StatusCode == 404) return NotFound();
        if (!result.Success || result.Data is null)
        { TempData["Notice"] = result.Message; return RedirectToAction(nameof(Index)); }
        return View(result.Data);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> MarkTransferred(Guid id, CancellationToken cancellationToken)
    {
        if (await auth.GetValidAsync(cancellationToken) is null) return RedirectToAction("Login", "Auth");
        var result = await api.SendAsync<object>(HttpMethod.Post, $"mark-transferred/{id}", null, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã ghi nhận thông báo chuyển khoản. Hệ thống sẽ xác nhận khi nhận được thanh toán." : result.Message;
        return RedirectToAction(nameof(PaymentStatus), new { id });
    }
}
