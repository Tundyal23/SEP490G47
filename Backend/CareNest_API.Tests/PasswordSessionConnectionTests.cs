using System.Security.Claims;
using CareNest_API.Hubs;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Http.Features;
using Microsoft.AspNetCore.SignalR;
using Microsoft.Extensions.Caching.Memory;

namespace CareNest_API.Tests;

public sealed class PasswordSessionConnectionTests
{
    [Theory]
    [InlineData("active", true)]
    [InlineData("revoked", false)]
    [InlineData("used", false)]
    [InlineData("expired", false)]
    [InlineData("missing", false)]
    [InlineData("commit-failure", false)]
    public async Task HubRechecksSessionUnderCredentialLockBeforeRegistering(string state, bool allowed)
    {
        var user = new User { Id = Guid.NewGuid(), Status = 1 };
        var token = new RefreshToken { UserId = user.Id, JwtId = "jwt-id", ExpiresAt = DateTime.UtcNow.AddDays(1),
            IsRevoked = state == "revoked", IsUsed = state == "used" };
        if (state == "expired") token.ExpiresAt = DateTime.UtcNow.AddMinutes(-1);
        using var db = new SessionSnapshotDb(user, state == "missing" ? [] : [token]);
        using var cache = new MemoryCache(new MemoryCacheOptions());
        var registry = new SessionConnectionRegistry();
        var locked = false;
        var users = Stub<IUserRepository>.Create((method, args) =>
        {
            Assert.Equal("WithCredentialLockAsync", method.Name);
            Assert.Equal(user.Id, args![0]);
            locked = true;
            var action = (Func<User, Task<bool>>)args[1]!;
            return state == "commit-failure" ? FailCommit(action) : action(user);
        });
        async Task<bool> FailCommit(Func<User, Task<bool>> action)
        {
            await action(user);
            throw new IOException("Injected connection registration commit failure");
        }
        var context = new ConnectionContext(user.Id);
        var joined = 0;
        var hub = new ChatHub(Stub<ICommunicationService>.Create((_, _) => throw new NotSupportedException()),
            cache, users, db, registry)
        {
            Context = context,
            Groups = Stub<IGroupManager>.Create((_, _) => { joined++; return Task.CompletedTask; })
        };
        if (state == "commit-failure") await Assert.ThrowsAsync<IOException>(() => hub.OnConnectedAsync());
        else await hub.OnConnectedAsync();
        Assert.True(locked);
        Assert.Equal(!allowed, context.Aborted);
        Assert.Equal(allowed ? 1 : 0, joined);
        Assert.Equal(allowed ? 1 : 0, registry.Capture(user.Id).Count);
        if (allowed)
        {
            await hub.OnDisconnectedAsync(null);
            Assert.Empty(registry.Capture(user.Id));
        }
    }

    [Fact]
    public void PostCommitAbortDoesNotDisconnectConnectionsRegisteredAfterTheSnapshot()
    {
        var registry = new SessionConnectionRegistry();
        var userId = Guid.NewGuid();
        var oldAborted = false;
        var freshAborted = false;
        registry.Register(userId, "old", () => oldAborted = true);
        var snapshot = registry.Capture(userId);
        registry.Register(userId, "fresh", () => freshAborted = true);
        registry.Abort(snapshot);
        Assert.True(oldAborted);
        Assert.False(freshAborted);
        Assert.Equal("fresh", Assert.Single(registry.Capture(userId)).ConnectionId);
    }

    private sealed class ConnectionContext(Guid userId) : HubCallerContext
    {
        public bool Aborted { get; private set; }
        public override string ConnectionId => "test-connection";
        public override string? UserIdentifier => userId.ToString();
        public override ClaimsPrincipal User { get; } = new(new ClaimsIdentity(
            [new Claim(ClaimTypes.NameIdentifier, userId.ToString()), new Claim("jti", "jwt-id")], "test"));
        public override IDictionary<object, object?> Items { get; } = new Dictionary<object, object?>();
        public override IFeatureCollection Features { get; } = new FeatureCollection();
        public override CancellationToken ConnectionAborted => CancellationToken.None;
        public override void Abort() => Aborted = true;
    }
}
