using System.Security.Claims;
using System.Text.Json;
using CareNest_API.Controllers;
using CareNest_API.DTOs.Profile;
using CareNest_API.Models;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Logging.Abstractions;

namespace CareNest_API.Tests;

public class OnboardingResponseTests
{
    [Fact]
    public async Task SavedProfileWithTrackedUserCycleReturnsSerializablePublicFields()
    {
        var user = new User { Id = Guid.NewGuid(), PasswordHash = "private-hash" };
        var profile = new CaregiverProfile
        {
            Id = Guid.NewGuid(), UserId = user.Id, User = user,
            Bio = "Giới thiệu", YearsOfExperience = 2,
            ExpectedRateMin = 8000000, ExpectedRateMax = 12000000, RateType = 0
        };
        user.CaregiverProfileUser = profile;
        var service = Stub<IOnboardingService>.Create((method, _) =>
            method.Name == "UpdateCaregiverProfileAsync"
                ? Task.FromResult(profile) : throw new NotSupportedException(method.Name));
        var controller = new OnboardingController(service, NullLogger<OnboardingController>.Instance)
        {
            ControllerContext = new ControllerContext
            {
                HttpContext = new DefaultHttpContext
                {
                    User = new ClaimsPrincipal(new ClaimsIdentity(
                        [new Claim(ClaimTypes.NameIdentifier, user.Id.ToString())], "test"))
                }
            }
        };

        var response = Assert.IsType<OkObjectResult>(
            await controller.UpdateCaregiverProfile(new UpdateCaregiverProfileRequest()));
        var json = JsonSerializer.Serialize(response.Value, new JsonSerializerOptions(JsonSerializerDefaults.Web));
        using var document = JsonDocument.Parse(json);
        Assert.True(document.RootElement.GetProperty("success").GetBoolean());
        var data = document.RootElement.GetProperty("data");
        Assert.Equal(profile.Id, data.GetProperty("id").GetGuid());
        Assert.Equal(8000000, data.GetProperty("expectedRateMin").GetDecimal());
        Assert.False(data.TryGetProperty("user", out _));
        Assert.DoesNotContain("private-hash", json);
    }
}
