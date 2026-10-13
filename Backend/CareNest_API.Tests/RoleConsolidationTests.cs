using System.Reflection;
using CareNest_API.Controllers;
using CareNest_API.Helpers;
using CareNest_API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Configuration;

namespace CareNest_API.Tests;

public sealed class RoleConsolidationTests
{
    [Theory]
    [InlineData("Family", "Family")]
    [InlineData("caregiver", "Caregiver")]
    [InlineData(" Moderator ", "Moderator")]
    [InlineData("MANAGER", "Manager")]
    [InlineData("Admin", null)]
    [InlineData("CustomerSupport", null)]
    [InlineData("Unknown", null)]
    public void OnlyActiveRolesCanBeNormalized(string input, string? expected) =>
        Assert.Equal(expected, SystemRoles.Normalize(input));

    [Fact]
    public void RetiredControllersAndRoleAuthorizationAreNotExposed()
    {
        var controllers = typeof(ManagerAccountsController).Assembly.GetTypes()
            .Where(type => !type.IsAbstract && typeof(ControllerBase).IsAssignableFrom(type))
            .ToArray();

        Assert.DoesNotContain(controllers, type =>
            type.Name.StartsWith("Admin", StringComparison.Ordinal) ||
            type.Name.StartsWith("CustomerSupport", StringComparison.Ordinal) ||
            type.Name is "ManagerApplicationBookingController" or "ManagerContractController" or
                "ManagerCustomerSupportController");

        foreach (var controller in controllers)
        {
            foreach (var route in controller.GetCustomAttributes<RouteAttribute>())
                Assert.DoesNotContain("api/admin", route.Template, StringComparison.OrdinalIgnoreCase);

            var members = new MemberInfo[] { controller }
                .Concat(controller.GetMethods(BindingFlags.Public | BindingFlags.Instance))
                .ToArray();
            foreach (var member in members)
            foreach (var authorization in member.GetCustomAttributes<AuthorizeAttribute>())
            {
                var roles = (authorization.Roles ?? string.Empty).Split(',', StringSplitOptions.TrimEntries);
                Assert.DoesNotContain(roles, role => role is "Admin" or "CustomerSupport");
            }
        }
    }

    [Fact]
    public void TechnicalConfigurationComesFromDeploymentConfiguration()
    {
        var config = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?>
        {
            ["Jwt:AccessTokenMinutes"] = "45",
            ["Auth:MaxOtpAttempts"] = "4",
            ["Email:FromName"] = "CareNest"
        }).Build();
        var provider = new SystemConfigurationProvider(config);

        Assert.Equal(45, provider.GetInt("Jwt.AccessTokenMinutes", 30));
        Assert.Equal(4, provider.GetInt("Auth.MaxOtpAttempts", 5));
        Assert.Equal("CareNest", provider.GetString("Email.FromName", "Default"));
        Assert.Throws<NotSupportedException>(() => provider.Set("Jwt.AccessTokenMinutes", "60"));
    }
}
