using System.Net.WebSockets;
using System.Security.Claims;
using System.Text;
using System.Text.Encodings.Web;
using CareNest_API.Data;
using CareNest_API.Hubs;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace CareNest_API.Tests;

public sealed class SessionConnectionTransportTests
{
    [Fact]
    public async Task RevocationSnapshotAbortsAnEstablishedRealSignalRWebSocket()
    {
        // A dedicated test host, not the production Program: no SQL, storage or hosted jobs.
        var user = new User { Id = TestAuthentication.UserId, Status = 1 };
        using var db = new SessionSnapshotDb(user, [new RefreshToken { UserId = user.Id, JwtId = "transport-jwt",
            ExpiresAt = DateTime.UtcNow.AddHours(1) }]);
        var registry = new SessionConnectionRegistry();
        var registered = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        async Task<bool> Register(Func<User, Task<bool>> action)
        {
            var result = await action(user);
            registered.TrySetResult();
            return result;
        }
        var builder = WebApplication.CreateBuilder(new WebApplicationOptions { EnvironmentName = "Testing" });
        builder.WebHost.UseUrls("http://127.0.0.1:0");
        builder.Logging.ClearProviders();
        builder.Services.AddMemoryCache();
        builder.Services.AddSignalR();
        builder.Services.AddSingleton(registry);
        builder.Services.AddSingleton<CareNestDbContext>(db);
        builder.Services.AddSingleton(Stub<IUserRepository>.Create((method, args) =>
        {
            Assert.Equal("WithCredentialLockAsync", method.Name);
            return Register((Func<User, Task<bool>>)args![1]!);
        }));
        builder.Services.AddSingleton(Stub<ICommunicationService>.Create((_, _) => throw new NotSupportedException()));
        builder.Services.AddAuthentication("transport-test")
            .AddScheme<AuthenticationSchemeOptions, TestAuthentication>("transport-test", _ => { });
        builder.Services.AddAuthorization();
        await using var app = builder.Build();
        app.UseAuthentication();
        app.UseAuthorization();
        app.MapHub<ChatHub>("/test-chat");
        await app.StartAsync();
        using var socket = new ClientWebSocket();
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(10));
        try
        {
            var address = new Uri(app.Urls.Single());
            await socket.ConnectAsync(new Uri($"ws://127.0.0.1:{address.Port}/test-chat"), timeout.Token);
            await socket.SendAsync(Encoding.UTF8.GetBytes("{\"protocol\":\"json\",\"version\":1}\u001e"),
                WebSocketMessageType.Text, true, timeout.Token);
            var buffer = new byte[1024];
            var handshake = await socket.ReceiveAsync(buffer, timeout.Token);
            Assert.Equal(WebSocketMessageType.Text, handshake.MessageType);
            await registered.Task.WaitAsync(timeout.Token);
            var snapshot = registry.Capture(user.Id);
            Assert.Single(snapshot);
            registry.Abort(snapshot);
            try
            {
                // Ignore any already queued control frames; closure must arrive before the deadline.
                WebSocketReceiveResult received;
                do { received = await socket.ReceiveAsync(new ArraySegment<byte>(buffer), timeout.Token); }
                while (received.MessageType != WebSocketMessageType.Close);
            }
            catch (WebSocketException) { /* Abrupt transport termination also disconnects the client. */ }
            Assert.Empty(registry.Capture(user.Id));
        }
        finally
        {
            socket.Abort();
            await app.StopAsync();
        }
    }

    private sealed class TestAuthentication(IOptionsMonitor<AuthenticationSchemeOptions> options,
        ILoggerFactory logger, UrlEncoder encoder) : AuthenticationHandler<AuthenticationSchemeOptions>(options, logger, encoder)
    {
        public static readonly Guid UserId = Guid.NewGuid();
        protected override Task<AuthenticateResult> HandleAuthenticateAsync() => Task.FromResult(AuthenticateResult.Success(
            new AuthenticationTicket(new ClaimsPrincipal(new ClaimsIdentity(
                [new Claim(ClaimTypes.NameIdentifier, UserId.ToString()), new Claim("jti", "transport-jwt")], Scheme.Name)), Scheme.Name)));
    }
}
