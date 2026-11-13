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

public class VerificationAuthorizationTests
{
    public static IEnumerable<object[]> Cases() =>
        from controller in new[] { typeof(CaregiverVerificationController), typeof(ModeratorVerificationController) }
        from action in controller.GetMethods(BindingFlags.Public | BindingFlags.Instance | BindingFlags.DeclaredOnly).Where(m => m.GetCustomAttributes<HttpMethodAttribute>().Any())
        from role in new[] { "Caregiver", "Family", "Admin", "Moderator", "Anonymous", "NoRole" }
        select new object[] { controller, action.Name, role, role == (controller == typeof(CaregiverVerificationController) ? "Caregiver" : "Moderator") ? 204 : role == "Anonymous" ? 401 : 403 };

    [Theory, MemberData(nameof(Cases))]
    public async Task EndpointsEnforceRoles(Type controller, string action, string role, int expected) =>
        Assert.Equal(expected, await RunAuthorization(controller, action, role));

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


}