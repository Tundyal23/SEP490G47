using System.Reflection;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using CareNest_API.DTOs.Auth;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using CareNest_API.Validations;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging.Abstractions;

namespace CareNest_API.Tests;

public class RoleSelectionTests
{
    [Theory]
    [InlineData("Admin")]
    [InlineData("Manager")]
    [InlineData("Moderator")]
    [InlineData("FinanceStaff")]
    [InlineData("Unknown")]
    [InlineData("")]
    public async Task OnlyPublicRolesCanBeSelfAssigned(string role)
    {
        var fixture = new Fixture();
        await Assert.ThrowsAsync<InvalidOperationException>(() => fixture.Service.SetRoleAsync(fixture.User.Id, role));
        Assert.Empty(fixture.Roles);
    }

    [Theory]
    [InlineData("Family")]
    [InlineData("Caregiver")]
    public async Task SelectionReturnsUpdatedJwtAndIsIdempotent(string role)
    {
        var fixture = new Fixture();
        var result = await fixture.Service.SetRoleAsync(fixture.User.Id, role.ToLowerInvariant());
        Assert.Equal([role], result.User.Roles);
        var jwt = new JwtSecurityTokenHandler().ReadJwtToken(result.AccessToken);
        Assert.Contains(jwt.Claims, c => c.Type == ClaimTypes.Role && c.Value == role);
        Assert.Contains(jwt.Claims, c => c.Type == "sub" && c.Value == fixture.User.Id.ToString());
        var repeated = await fixture.Service.SetRoleAsync(fixture.User.Id, role);
        Assert.Single(fixture.Roles);
        Assert.NotEqual(result.RefreshToken, repeated.RefreshToken);
    }

    [Theory]
    [InlineData("Family", "Caregiver")]
    [InlineData("Caregiver", "Family")]
    [InlineData("Admin", "Family")]
    public async Task ExistingRoleCannotBeReplaced(string existing, string requested)
    {
        var fixture = new Fixture(); fixture.Roles.Add(existing);
        await Assert.ThrowsAsync<InvalidOperationException>(() => fixture.Service.SetRoleAsync(fixture.User.Id, requested));
        Assert.Equal([existing], fixture.Roles);
    }

    [Fact]
    public async Task UnverifiedAccountCannotSelectRole()
    {
        var fixture = new Fixture(); fixture.User.EmailConfirmed = false;
        await Assert.ThrowsAsync<InvalidOperationException>(() => fixture.Service.SetRoleAsync(fixture.User.Id, "Family"));
        Assert.Empty(fixture.Roles);
    }

    private sealed class Fixture
    {
        public User User { get; } = new() { Id = Guid.NewGuid(), Email = "test@example.com", Status = 1, EmailConfirmed = true };
        public List<string> Roles { get; } = [];
        public AuthService Service { get; }
        public Fixture()
        {
            var repo = Stub<IUserRepository>.Create((method, args) => method.Name switch
            {
                "WithRoleSelectionLockAsync" => ((Func<User, Task<LoginResponse>>)args![1]!).Invoke(User),
                "GetRolesAsync" => Task.FromResult(Roles.ToList()),
                "AssignRoleAsync" => Assign((Guid)args![0]!, (string)args[1]!),
                "SaveChangesAsync" => Task.CompletedTask,
                _ => throw new NotSupportedException(method.Name)
            });
            var provider = Stub<ISystemConfigurationProvider>.Create((method, args) => args![1]);
            var config = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?>
            { ["Jwt:Key"] = "test-key-for-unit-tests-only-at-least-thirty-two-bytes", ["Jwt:Issuer"] = "tests", ["Jwt:Audience"] = "tests" }).Build();
            Service = new AuthService(repo,
                Stub<IRefreshTokenRepository>.Create((m, a) => m.Name == "SaveChangesAsync" ? Task.CompletedTask : null),
                new JwtService(config, provider), Stub<IOtpService>.Create((m, a) => null), Stub<IEmailService>.Create((m, a) => null),
                new PasswordValidator(provider), config, NullLogger<AuthService>.Instance,
                Stub<IAvatarUrlResolver>.Create((m, a) => null), provider,
                new SessionConnectionRegistry(),
                Stub<IAuditLogService>.Create((m, a) => null));
        }
        private Task Assign(Guid id, string role) { Assert.Equal(User.Id, id); Roles.Add(role); return Task.CompletedTask; }
    }
}

public class Stub<T> : DispatchProxy where T : class
{
    public Func<MethodInfo, object?[]?, object?> Handler { get; set; } = null!;
    public static T Create(Func<MethodInfo, object?[]?, object?> handler)
    {
        var proxy = Create<T, Stub<T>>(); ((Stub<T>)(object)proxy).Handler = handler; return proxy;
    }
    protected override object? Invoke(MethodInfo? method, object?[]? args) => Handler(method!, args);
}
