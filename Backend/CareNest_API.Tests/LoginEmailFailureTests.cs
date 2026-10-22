using CareNest_API.Controllers;
using CareNest_API.DTOs.Auth;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Logging.Abstractions;
using System.Text.Json;

namespace CareNest_API.Tests;

public class LoginEmailFailureTests
{
    [Fact]
    public async Task OtpDeliveryFailureReturnsActionableMessageWithoutSessionOrSecrets()
    {
        var service = Stub<IAuthService>.Create((_, _) =>
            Task.FromException<(LoginResponse? Response, bool IsPending)>(
                new EmailDeliveryException(new Exception("internal SMTP credential details"))));
        var controller = new AuthController(service, NullLogger<AuthController>.Instance);
        var response = Assert.IsType<ObjectResult>(await controller.Login(
            new LoginRequest { Email = "pending@example.com", Password = "test-only" }));
        Assert.Equal(503, response.StatusCode);
        var json = JsonSerializer.Serialize(response.Value);
        Assert.Contains("email", json);
        Assert.DoesNotContain("internal SMTP credential details", json);
        Assert.DoesNotContain("accessToken", json);
    }
}
