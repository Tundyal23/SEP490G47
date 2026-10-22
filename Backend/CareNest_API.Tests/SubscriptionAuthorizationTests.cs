using System.Net;
using System.Reflection;
using System.Security.Claims;
using System.Text.Encodings.Web;
using CareNest_API.Controllers;
using CareNest_API.DTOs.Subcription;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Routing;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace CareNest_API.Tests;

public class SubscriptionAuthorizationTests
{
    private static readonly string[] UserActions =
    [
        nameof(SubscriptionController.GetContext), nameof(SubscriptionController.GetTransactionPage),
        nameof(SubscriptionController.GetCurrentSubscription), nameof(SubscriptionController.GetHistory),
        nameof(SubscriptionController.GetTransactionHistory), nameof(SubscriptionController.Subscribe),
        nameof(SubscriptionController.CreatePayment), nameof(SubscriptionController.GetPaymentStatus),
        nameof(SubscriptionController.MarkTransferred), nameof(SubscriptionController.CancelCurrent)
    ];
    private static readonly string[] ManagementActions =
    [
        nameof(SubscriptionController.AdminViewSubscriptionPlanList), nameof(SubscriptionController.AdminViewSubscriptionPlanDetail),
        nameof(SubscriptionController.AdminCreateSubscriptionPlan), nameof(SubscriptionController.AdminUpdateSubscriptionPlan),
        nameof(SubscriptionController.AdminUpdateSubscriptionPlanStatus)
    ];
    private static readonly string[] Roles =
        ["Family", "Caregiver", "Manager", "FinanceStaff", "Admin", "Moderator", "CustomerSupport", "Unassigned", "Unknown", "NoRole", "Anonymous"];

    public static IEnumerable<object[]> UserEndpointCases() => Cases(UserActions, ["Family", "Caregiver"]);
    // SRS Permission Matrix gives Manager plan management and Admin no access;
    // FinanceStaff is supported by the existing manager/finance controller and SRS actor.
    public static IEnumerable<object[]> ManagementEndpointCases() => Cases(ManagementActions, ["Manager", "FinanceStaff"]);
    public static IEnumerable<object[]> ExistingManagementEndpointCases() => Cases(
        ["GetPlans", "GetPlanDetail", "CreatePlan", "UpdatePlan", "UpdatePlanStatus", "UpdateDisplayOrder"], ["Manager", "FinanceStaff"]);
    public static IEnumerable<object[]> PublicPlanCases() =>
        from action in new[] { nameof(SubscriptionController.GetPlans), nameof(SubscriptionController.GetPlanByCode) }
        from role in Roles select new object[] { action, role };

    private static IEnumerable<object[]> Cases(string[] actions, string[] allowed) =>
        from action in actions from role in Roles
        select new object[] { action, role, allowed.Contains(role) ? 204 : role == "Anonymous" ? 401 : 403 };

    [Theory, MemberData(nameof(UserEndpointCases))]
    public async Task UserEndpointsEnforceTheirEffectivePolicy(string action, string role, int expected) =>
        Assert.Equal(expected, await RunAuthorization(typeof(SubscriptionController), action, role));

    [Theory, MemberData(nameof(ManagementEndpointCases))]
    public async Task LegacyManagementEndpointsFollowPermissionMatrix(string action, string role, int expected) =>
        Assert.Equal(expected, await RunAuthorization(typeof(SubscriptionController), action, role));

    [Theory, MemberData(nameof(ExistingManagementEndpointCases))]
    public async Task ExistingManagerFinanceEndpointsKeepTheSameRoleBoundary(string action, string role, int expected) =>
        Assert.Equal(expected, await RunAuthorization(typeof(ManagerSubscriptionPlanController), action, role));

    [Theory, MemberData(nameof(PublicPlanCases))]
    public async Task PublishedPlanEndpointsRemainPublic(string action, string role) =>
        Assert.Equal(204, await RunAuthorization(typeof(SubscriptionController), action, role));

    // This executes the framework authorization middleware and its challenge/forbid handling,
    // not just a reflection assertion. No HTTP listener, application startup, DB or real JWT is used.
    private static async Task<int> RunAuthorization(Type controller, string action, string role)
    {
        var services = new ServiceCollection();
        services.AddLogging();
        services.AddAuthentication("authorization-tests")
            .AddScheme<AuthenticationSchemeOptions, TestAuthenticationHandler>("authorization-tests", _ => { });
        services.AddAuthorization();
        await using var provider = services.BuildServiceProvider();
        var method = controller.GetMethod(action)!;
        var metadata = controller.GetCustomAttributes().Concat(method.GetCustomAttributes()).ToArray();
        var context = new DefaultHttpContext { RequestServices = provider, User = Principal(role) };
        context.SetEndpoint(new Endpoint(_ => Task.CompletedTask, new EndpointMetadataCollection(metadata), action));
        var middleware = new AuthorizationMiddleware(
            next => { next.Response.StatusCode = 204; return Task.CompletedTask; },
            provider.GetRequiredService<IAuthorizationPolicyProvider>());
        await middleware.Invoke(context);
        return context.Response.StatusCode;
    }

    private sealed class TestAuthenticationHandler(
        IOptionsMonitor<AuthenticationSchemeOptions> options, ILoggerFactory logger, UrlEncoder encoder)
        : AuthenticationHandler<AuthenticationSchemeOptions>(options, logger, encoder)
    {
        protected override Task<AuthenticateResult> HandleAuthenticateAsync() => Task.FromResult(AuthenticateResult.NoResult());
    }

    private static ClaimsPrincipal Principal(string role, Guid? userId = null)
    {
        if (role == "Anonymous") return new ClaimsPrincipal(new ClaimsIdentity());
        var claims = new List<Claim> { new(ClaimTypes.NameIdentifier, (userId ?? Guid.NewGuid()).ToString()) };
        if (role != "NoRole") claims.Add(new Claim(ClaimTypes.Role, role));
        return new ClaimsPrincipal(new ClaimsIdentity(claims, "authorization-tests"));
    }

    [Fact]
    public void EverySubscriptionActionHasAnExplicitAccessCategory()
    {
        var actual = typeof(SubscriptionController).GetMethods(BindingFlags.Public | BindingFlags.Instance | BindingFlags.DeclaredOnly)
            .Where(m => m.GetCustomAttributes<HttpMethodAttribute>().Any()).Select(m => m.Name).OrderBy(n => n);
        var expected = UserActions.Concat(ManagementActions).Concat(
            [nameof(SubscriptionController.GetPlans), nameof(SubscriptionController.GetPlanByCode),
             nameof(SubscriptionController.PayOsWebhook), nameof(SubscriptionController.CassoWebhook)]).OrderBy(n => n);
        Assert.Equal(expected, actual);
        Assert.Null(typeof(SubscriptionController).GetCustomAttribute<AuthorizeAttribute>()!.Roles);
    }

    [Theory]
    [InlineData("GetContext", "context")]
    [InlineData("GetTransactionPage", "transaction-page")]
    [InlineData("GetCurrentSubscription", "me")]
    [InlineData("GetHistory", "history")]
    [InlineData("GetTransactionHistory", "transactions")]
    [InlineData("Subscribe", "subscribe")]
    [InlineData("CreatePayment", "create-payment")]
    [InlineData("GetPaymentStatus", "payment-status/{transactionId:guid}")]
    [InlineData("MarkTransferred", "mark-transferred/{transactionId:guid}")]
    [InlineData("CancelCurrent", "cancel-current")]
    [InlineData("GetPlans", "plans")]
    [InlineData("GetPlanByCode", "plans/{code}")]
    [InlineData("PayOsWebhook", "payos/webhook")]
    [InlineData("CassoWebhook", "casso/webhook")]
    [InlineData("AdminViewSubscriptionPlanList", "/api/Admin/admin-view-subscription-plan-list")]
    [InlineData("AdminViewSubscriptionPlanDetail", "/api/Admin/admin-view-subscription-plan-detail/{id:guid}")]
    [InlineData("AdminCreateSubscriptionPlan", "/api/Admin/admin-create-subscription-plan")]
    [InlineData("AdminUpdateSubscriptionPlan", "/api/Admin/admin-update-subscription-plan/{id:guid}")]
    [InlineData("AdminUpdateSubscriptionPlanStatus", "/api/Admin/admin-update-subscription-plan-status/{id:guid}")]
    public void ExistingRouteTemplatesArePreserved(string action, string template) =>
        Assert.Equal(template, typeof(SubscriptionController).GetMethod(action)!.GetCustomAttribute<HttpMethodAttribute>()!.Template);

    [Theory]
    [InlineData("PayOsWebhook")]
    [InlineData("CassoWebhook")]
    public async Task WebhooksDoNotRequireUserJwtButStillHaveProviderGuards(string action)
    {
        Assert.NotNull(typeof(SubscriptionController).GetMethod(action)!.GetCustomAttribute<AllowAnonymousAttribute>());
        Assert.Equal(204, await RunAuthorization(typeof(SubscriptionController), action, "Anonymous"));
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task PayOsMustVerifySignatureBeforeDispatch(bool valid)
    {
        var calls = 0;
        var service = Stub<ISubscriptionService>.Create((method, _) =>
        {
            Assert.Equal("handlePayOsWebhook", method.Name);
            calls++;
            return Task.FromResult(1);
        });
        var payos = Stub<IPayOsService>.Create((method, _) =>
        {
            Assert.Equal("isWebhookValid", method.Name);
            return valid;
        });
        var controller = Controller(service, payos: payos);
        var result = await controller.PayOsWebhook(new PayOsWebhookRequest());
        if (valid) Assert.IsType<OkObjectResult>(result); else Assert.IsType<UnauthorizedObjectResult>(result);
        Assert.Equal(valid ? 1 : 0, calls);
    }

    [Theory]
    [InlineData(null, "test-only-provider-token", false)]
    [InlineData("wrong", "test-only-provider-token", false)]
    [InlineData("test-only-provider-token", "", false)]
    [InlineData("test-only-provider-token", "test-only-provider-token", true)]
    public async Task CassoRequiresConfiguredMatchingProviderToken(string? supplied, string configured, bool valid)
    {
        var calls = 0;
        var service = Stub<ISubscriptionService>.Create((method, _) =>
        {
            Assert.Equal("handleCassoWebhook", method.Name);
            calls++;
            return Task.FromResult(1);
        });
        using var client = new HttpClient();
        var casso = new CassoService(Stub<IHttpClientFactory>.Create((_, _) => client),
            Microsoft.Extensions.Options.Options.Create(new CassoOptions { WebhookSecureToken = configured }));
        var controller = Controller(service, casso: casso);
        if (supplied != null) controller.Request.Headers["secure-token"] = supplied;
        var result = await controller.CassoWebhook(new CassoWebhookRequest());
        if (valid) Assert.IsType<OkObjectResult>(result); else Assert.IsType<UnauthorizedObjectResult>(result);
        Assert.Equal(valid ? 1 : 0, calls);
    }

    [Theory]
    [InlineData("GetContext")]
    [InlineData("GetTransactionPage")]
    [InlineData("GetCurrentSubscription")]
    [InlineData("GetHistory")]
    [InlineData("GetTransactionHistory")]
    [InlineData("Subscribe")]
    [InlineData("CreatePayment")]
    [InlineData("GetPaymentStatus")]
    [InlineData("MarkTransferred")]
    [InlineData("CancelCurrent")]
    public async Task PersonalActionsUseJwtSubjectForTheirServiceCall(string action)
    {
        var owner = Guid.NewGuid();
        var calls = 0;
        var service = Stub<ISubscriptionService>.Create((method, args) =>
        {
            calls++;
            Assert.Equal(owner, (Guid)args![0]!);
            return method.Name switch
            {
                "getContext" => Task.FromResult(new SubscriptionContextResponse()),
                "getTransactionPage" => Task.FromResult(new SubscriptionTransactionPageResponse()),
                "getCurrentSubscription" => Task.FromResult<UserSubscriptionResponse?>(null),
                "getHistory" => Task.FromResult(new List<UserSubscriptionResponse>()),
                "getTransactionHistory" => Task.FromResult(new List<SubscriptionTransactionResponse>()),
                "subscribe" => Task.FromResult(new UserSubscriptionResponse()),
                "createPayment" => Task.FromResult(new SubscriptionPaymentSessionResponse()),
                "getPaymentStatus" => Task.FromResult(new SubscriptionPaymentStatusResponse()),
                "markTransferred" => Task.FromResult(new MarkSubscriptionTransferredResponse()),
                "cancelCurrentSubscription" => Task.FromResult(new UserSubscriptionResponse()),
                _ => throw new NotSupportedException(method.Name)
            };
        });
        var controller = Controller(service);
        controller.HttpContext.User = Principal("Family", owner);
        controller.Request.QueryString = new QueryString("?userId=" + Guid.NewGuid());
        var transaction = Guid.NewGuid();
        IActionResult result = action switch
        {
            "GetContext" => await controller.GetContext(),
            "GetTransactionPage" => await controller.GetTransactionPage(),
            "GetCurrentSubscription" => await controller.GetCurrentSubscription(),
            "GetHistory" => await controller.GetHistory(),
            "GetTransactionHistory" => await controller.GetTransactionHistory(),
            "Subscribe" => await controller.Subscribe(new SubscribeRequest()),
            "CreatePayment" => await controller.CreatePayment(new CreateSubscriptionPaymentRequest()),
            "GetPaymentStatus" => await controller.GetPaymentStatus(transaction),
            "MarkTransferred" => await controller.MarkTransferred(transaction),
            "CancelCurrent" => await controller.CancelCurrent(),
            _ => throw new NotSupportedException(action)
        };
        Assert.IsType<OkObjectResult>(result);
        Assert.Equal(1, calls);
    }

    [Fact]
    public async Task MissingJwtSubjectDoesNotDispatchPersonalDataRequests()
    {
        var service = Stub<ISubscriptionService>.Create((_, _) => throw new InvalidOperationException("Missing subject must not reach the service"));
        var controller = Controller(service);
        controller.HttpContext.User = new ClaimsPrincipal(new ClaimsIdentity([new Claim(ClaimTypes.Role, "Family")], "authorization-tests"));
        foreach (var action in UserActions)
        {
            var method = typeof(SubscriptionController).GetMethod(action)!;
            var arguments = method.GetParameters().Select(parameter =>
                parameter.HasDefaultValue ? parameter.DefaultValue :
                parameter.ParameterType == typeof(Guid) ? (object)Guid.NewGuid() :
                Activator.CreateInstance(parameter.ParameterType)).ToArray();
            var result = await (Task<IActionResult>)method.Invoke(controller, arguments)!;
            Assert.IsType<UnauthorizedObjectResult>(result);
        }
    }
    private static SubscriptionController Controller(ISubscriptionService service, IPayOsService? payos = null, ICassoService? casso = null) =>
        new(service, casso ?? Stub<ICassoService>.Create((_, _) => throw new InvalidOperationException("Unexpected provider call")),
            payos ?? Stub<IPayOsService>.Create((_, _) => throw new InvalidOperationException("Unexpected provider call")))
        { ControllerContext = new ControllerContext { HttpContext = new DefaultHttpContext() } };
}
