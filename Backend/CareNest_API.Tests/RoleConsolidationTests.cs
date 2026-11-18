using System.Reflection;
using CareNest_API.Controllers;
using CareNest_API.Helpers;
using CareNest_API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Configuration;

namespace CareNest_API.Tests;

public sealed class RoleAuthorizationTests
{
    [Theory]
    [InlineData("Manager", true)]
    [InlineData("Admin", true)]
    [InlineData("Moderator", true)]
    [InlineData("FinanceStaff", true)]
    [InlineData("Family", false)]
    [InlineData("Caregiver", false)]
    public void OnlyInternalStaffCanHaveEmailConfirmedByAccountAdministrator(string role, bool expected) =>
        Assert.Equal(expected, AccountStatusPolicy.CanAdministrativelyConfirmEmail([role]));

    [Fact]
    public void MixedPublicAndStaffRolesCannotBypassEmailVerification() =>
        Assert.False(AccountStatusPolicy.CanAdministrativelyConfirmEmail([SystemRoles.Manager, SystemRoles.Family]));

    [Theory]
    [InlineData("Family", "Family")]
    [InlineData("caregiver", "Caregiver")]
    [InlineData(" Moderator ", "Moderator")]
    [InlineData("MANAGER", "Manager")]
    [InlineData("Admin", "Admin")]
    [InlineData("financeStaff", "FinanceStaff")]
    [InlineData("CustomerSupport", null)]
    [InlineData("Unknown", null)]
    public void SupportedRolesCanBeNormalized(string input, string? expected) =>
        Assert.Equal(expected, SystemRoles.Normalize(input));

    [Fact]
    public void RetiredCustomerSupportFeaturesAreNotExposedAndNewRolesHaveExpectedAuthorization()
    {
        var controllers = typeof(ManagerAccountsController).Assembly.GetTypes()
            .Where(type => !type.IsAbstract && typeof(ControllerBase).IsAssignableFrom(type))
            .ToArray();

        Assert.DoesNotContain(controllers, type =>
            type.Name.StartsWith("CustomerSupport", StringComparison.Ordinal) ||
            type.Name is "ManagerCustomerSupportController");

        Assert.Contains(controllers, type => type == typeof(ManagerApplicationBookingController));
        Assert.Contains(controllers, type => type == typeof(ManagerContractController));
        Assert.Contains(controllers, type => type == typeof(ManagerReportController));
        Assert.Equal("Manager", typeof(ManagerReportController)
            .GetCustomAttribute<AuthorizeAttribute>()?.Roles);
        Assert.Equal("Moderator", typeof(ReportController)
            .GetMethod(nameof(ReportController.ModeratorEscalateReport))?
            .GetCustomAttribute<AuthorizeAttribute>()?.Roles);

        var foundAdminRoute = false;
        var foundFinanceAuthorization = false;
        foreach (var controller in controllers)
        {
            foreach (var route in controller.GetCustomAttributes<RouteAttribute>())
                foundAdminRoute |= route.Template?.StartsWith("api/admin/", StringComparison.OrdinalIgnoreCase) == true;

            var members = new MemberInfo[] { controller }
                .Concat(controller.GetMethods(BindingFlags.Public | BindingFlags.Instance))
                .ToArray();
            foreach (var member in members)
            foreach (var authorization in member.GetCustomAttributes<AuthorizeAttribute>())
            {
                var roles = (authorization.Roles ?? string.Empty).Split(',', StringSplitOptions.TrimEntries);
                Assert.DoesNotContain(roles, role => role == "CustomerSupport");
                foundFinanceAuthorization |= roles.Contains("FinanceStaff");
            }
        }

        Assert.True(foundAdminRoute);
        Assert.True(foundFinanceAuthorization);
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
