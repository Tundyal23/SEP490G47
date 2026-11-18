using System.Reflection;
using System.Text;
using CareNest_API.Data;
using CareNest_API.DTOs.Auth;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using CareNest_API.Validations;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.IdentityModel.Tokens;

namespace CareNest_API.Tests;

// Repository/transaction doubles: these tests do not claim SQL Server integration coverage.
public sealed class PasswordSecurityTests
{
    [Fact]
    public async Task PendingLoginSendsVerificationOutsideCredentialTransactionWithoutIssuingSession()
    {
        var f = new Fixture();
        f.User.Status = (int)UserStatus.Pending;
        var result = await f.Service.LoginAsync(new() { Email = f.User.Email, Password = Fixture.OldPassword });
        Assert.True(result.IsPending);
        Assert.Null(result.Response);
        Assert.Equal(1, f.EmailCalls);
        Assert.Empty(f.Tokens);
    }

    [Fact]
    public async Task FailedLoginsStillCommitLockoutAndRevokeSessions()
    {
        var f = new Fixture();
        var old = await f.Login(Fixture.OldPassword);
        for (var i = 0; i < 5; i++)
            await Assert.ThrowsAsync<UnauthorizedAccessException>(() => f.Login("WrongPass1!"));
        Assert.Equal(5, f.User.FailedLoginCount);
        Assert.True(f.User.LockedUntilUtc > DateTime.UtcNow);
        Assert.All(f.Tokens, token => Assert.True(token.IsRevoked));
        Assert.Equal(401, await f.ProtectedRequest(old.AccessToken));
        await Assert.ThrowsAsync<UnauthorizedAccessException>(() => f.Login(Fixture.OldPassword));
    }

    [Fact]
    public async Task InvalidPasswordDoesNotReadOrConsumeOtpOrOpenTransaction()
    {
        var f = new Fixture();
        await Assert.ThrowsAsync<InvalidOperationException>(() => f.Reset("lowercaseonly"));
        Assert.Equal(0, f.OtpReads);
        Assert.Equal(0, f.Transactions);
        Assert.False(f.Otp.IsUsed);
        Assert.Equal(0, f.Otp.AttemptCount);
        await f.Reset(); // The same OTP remains usable with a valid password.
        Assert.True(f.Otp.IsUsed);
    }

    [Fact]
    public async Task ValidOtpCanOnlyBeUsedOnce()
    {
        var f = new Fixture();
        await f.Reset();
        var hash = f.User.PasswordHash;
        await Assert.ThrowsAsync<InvalidOperationException>(() => f.Reset("AnotherPass2!"));
        Assert.Equal(hash, f.User.PasswordHash);
        Assert.True(f.Otp.IsUsed);
        Assert.Equal(1, f.Otp.AttemptCount);
    }

    [Fact]
    public async Task ConcurrentResetsOnlyOneConsumesOtp()
    {
        var f = new Fixture();
        f.PauseNextTransaction();
        var first = f.Reset();
        await f.TransactionEntered.Task;
        var second = f.Reset("AnotherPass2!");
        f.ResumeTransaction();
        await first;
        await Assert.ThrowsAsync<InvalidOperationException>(() => second);
        Assert.True(BCrypt.Net.BCrypt.Verify(Fixture.NewPassword, f.User.PasswordHash));
        Assert.Equal(1, f.Otp.AttemptCount);
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task SuccessfulPasswordChangeRevokesEveryOldSessionAndNewPasswordLogsIn(bool reset)
    {
        var f = new Fixture();
        var old = await f.Login(Fixture.OldPassword);
        // Include an additional session, already-used and already-revoked records.
        var extra = f.AddSession();
        f.AddSession().IsUsed = true;
        f.AddSession().IsRevoked = true;
        var aborted = 0;
        f.Connections.Register(f.User.Id, "old-chat", () =>
        {
            Assert.False(f.IsInsideTransaction);
            aborted++;
        });
        var otherUser = Guid.NewGuid();
        f.Connections.Register(otherUser, "other-chat", () => throw new InvalidOperationException("Wrong account"));
        Assert.Equal(204, await f.ProtectedRequest(old.AccessToken));

        if (reset) await f.Reset(); else await f.Change();

        Assert.All(f.Tokens, token => Assert.True(token.IsRevoked));
        Assert.True(extra.IsRevoked);
        Assert.Equal(1, aborted);
        Assert.Empty(f.Connections.Capture(f.User.Id));
        Assert.Single(f.Connections.Capture(otherUser));
        Assert.Equal(401, await f.ProtectedRequest(old.AccessToken));
        await Assert.ThrowsAsync<UnauthorizedAccessException>(() => f.Service.RefreshTokenAsync(new()
            { AccessToken = old.AccessToken, RefreshToken = old.RefreshToken }));
        await Assert.ThrowsAsync<UnauthorizedAccessException>(() => f.Login(Fixture.OldPassword));
        Assert.Equal(1, f.User.FailedLoginCount); // Failed attempts must survive the transaction.
        var fresh = await f.Login(Fixture.NewPassword);
        Assert.Equal(204, await f.ProtectedRequest(fresh.AccessToken));
        Assert.Equal(0, f.User.FailedLoginCount);
        Assert.NotEqual(old.RefreshToken, fresh.RefreshToken);
    }

    [Fact]
    public async Task WrongCurrentPasswordDoesNotRevokeSessionsOrChangeHash()
    {
        var f = new Fixture();
        var old = await f.Login(Fixture.OldPassword);
        var hash = f.User.PasswordHash;
        await Assert.ThrowsAsync<UnauthorizedAccessException>(() => f.Service.ChangePasswordAsync(f.User.Id,
            new() { CurrentPassword = "WrongPass1!", NewPassword = Fixture.NewPassword }));
        Assert.Equal(hash, f.User.PasswordHash);
        Assert.False(f.Tokens.Single().IsRevoked);
        Assert.Equal(204, await f.ProtectedRequest(old.AccessToken));
    }

    [Fact]
    public async Task WrongOtpCommitsAttemptWithoutChangingPasswordOrRevokingSession()
    {
        var f = new Fixture();
        var old = await f.Login(Fixture.OldPassword);
        var hash = f.User.PasswordHash;
        for (var i = 0; i < 5; i++)
            await Assert.ThrowsAsync<InvalidOperationException>(() => f.Reset(code: "999999"));
        Assert.Equal(5, f.Otp.AttemptCount);
        await Assert.ThrowsAsync<InvalidOperationException>(() => f.Reset());
        Assert.False(f.Otp.IsUsed);
        Assert.Equal(hash, f.User.PasswordHash);
        Assert.Equal(204, await f.ProtectedRequest(old.AccessToken));
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task ExpiredOrUsedOtpCannotResetPassword(bool expired)
    {
        var f = new Fixture();
        if (expired) f.Otp.ExpiresAt = DateTime.UtcNow.AddMinutes(-1); else f.Otp.IsUsed = true;
        await Assert.ThrowsAsync<InvalidOperationException>(() => f.Reset());
        Assert.True(BCrypt.Net.BCrypt.Verify(Fixture.OldPassword, f.User.PasswordHash));
    }

    [Theory]
    [InlineData(1)] // OTP SaveChanges fails.
    [InlineData(2)] // Password/session SaveChanges fails after OTP save.
    [InlineData(3)] // Final transaction SaveChanges fails.
    [InlineData(4)] // Transaction commit fails after all saves.
    public async Task ResetFailureRollsBackOtpPasswordAndSessionStateInTransactionDouble(int failurePoint)
    {
        var f = new Fixture();
        var old = await f.Login(Fixture.OldPassword);
        var hash = f.User.PasswordHash;
        f.SaveCalls = 0;
        f.FailAt = failurePoint;
        f.Connections.Register(f.User.Id, "chat", () => throw new InvalidOperationException("Aborted before commit"));
        await Assert.ThrowsAsync<IOException>(() => f.Reset());
        Assert.Single(f.Connections.Capture(f.User.Id));
        Assert.Equal(hash, f.User.PasswordHash);
        Assert.Null(f.User.UpdatedAt);
        Assert.False(f.Otp.IsUsed);
        Assert.Null(f.Otp.UsedAt);
        Assert.Equal(0, f.Otp.AttemptCount);
        Assert.All(f.Tokens, token => Assert.False(token.IsRevoked));
        Assert.Equal(204, await f.ProtectedRequest(old.AccessToken));
        f.FailAt = 0;
        f.Connections.Remove("chat");
        await f.Reset();
    }

    [Theory]
    [InlineData(1)]
    [InlineData(2)]
    [InlineData(3)]
    public async Task ChangeFailureRollsBackPasswordAndSessionsInTransactionDouble(int failurePoint)
    {
        var f = new Fixture();
        var old = await f.Login(Fixture.OldPassword);
        var hash = f.User.PasswordHash;
        f.SaveCalls = 0;
        f.FailAt = failurePoint;
        f.Connections.Register(f.User.Id, "chat", () => throw new InvalidOperationException("Aborted before commit"));
        await Assert.ThrowsAsync<IOException>(() => f.Change());
        Assert.Single(f.Connections.Capture(f.User.Id));
        Assert.Equal(hash, f.User.PasswordHash);
        Assert.All(f.Tokens, token => Assert.False(token.IsRevoked));
        Assert.Equal(204, await f.ProtectedRequest(old.AccessToken));
    }

    [Fact]
    public async Task RefreshQueuedBehindResetCannotIssueASurvivingSession()
    {
        var f = new Fixture();
        var old = await f.Login(Fixture.OldPassword);
        f.PauseNextTransaction();
        var reset = f.Reset();
        await f.TransactionEntered.Task;
        var refresh = f.Service.RefreshTokenAsync(new() { AccessToken = old.AccessToken, RefreshToken = old.RefreshToken });
        f.ResumeTransaction();
        await reset;
        await Assert.ThrowsAsync<UnauthorizedAccessException>(() => refresh);
        Assert.Single(f.Tokens);
        Assert.True(f.Tokens.Single().IsRevoked);
    }

    [Fact]
    public async Task SessionIssuedBeforeResetCommitIsAlsoRevoked()
    {
        var f = new Fixture();
        var old = await f.Login(Fixture.OldPassword);
        f.PauseNextTransaction();
        var refresh = f.Service.RefreshTokenAsync(new() { AccessToken = old.AccessToken, RefreshToken = old.RefreshToken });
        await f.TransactionEntered.Task;
        var reset = f.Reset();
        f.ResumeTransaction();
        var rotated = await refresh;
        await reset;
        Assert.All(f.Tokens, token => Assert.True(token.IsRevoked));
        Assert.Equal(401, await f.ProtectedRequest(rotated.AccessToken));
    }

    [Fact]
    public async Task OldPasswordLoginQueuedBehindResetCannotCreateSession()
    {
        var f = new Fixture();
        f.PauseNextTransaction();
        var reset = f.Reset();
        await f.TransactionEntered.Task;
        var login = f.Login(Fixture.OldPassword);
        f.ResumeTransaction();
        await reset;
        await Assert.ThrowsAsync<UnauthorizedAccessException>(() => login);
        Assert.Empty(f.Tokens);
    }

    [Fact]
    public async Task PasswordResetOtpRepositoryRefusesConsumptionWithoutAnExplicitTransaction()
    {
        // No connection is opened; the repository must reject before executing any SQL.
        await using var db = new CareNestDbContext(new DbContextOptionsBuilder<CareNestDbContext>()
            .UseSqlServer("Server=unused;Database=unused;Integrated Security=true").Options);
        var exception = await Assert.ThrowsAsync<InvalidOperationException>(() =>
            new OtpRepository(db).FindActiveAsync("user@example.com", OtpPurpose.ForgotPassword, 5));
        Assert.Contains("transaction", exception.Message);
    }

    private sealed class Fixture
    {
        public const string OldPassword = "OldPassword1!";
        public const string NewPassword = "NewPassword2!";
        public User User { get; } = new() { Id = Guid.NewGuid(), Email = "user@example.com",
            AuthProvider = (int)AuthProvider.Email, Status = 1, EmailConfirmed = true,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(OldPassword, workFactor: 4) };
        public OtpCode Otp { get; } = new() { Id = Guid.NewGuid(), Email = "user@example.com", Code = "123456",
            Purpose = (int)OtpPurpose.ForgotPassword, ExpiresAt = DateTime.UtcNow.AddMinutes(10) };
        public List<RefreshToken> Tokens { get; } = [];
        public SessionConnectionRegistry Connections { get; } = new();
        public AuthService Service { get; }
        public IConfiguration Config { get; }
        public int OtpReads, Transactions, SaveCalls, FailAt, EmailCalls;
        private bool _insideTransaction;
        public bool IsInsideTransaction => _insideTransaction;
        public TaskCompletionSource TransactionEntered { get; private set; } = NewSignal();
        private TaskCompletionSource? _resume;
        private readonly SemaphoreSlim _gate = new(1, 1);
        private static TaskCompletionSource NewSignal() => new(TaskCreationOptions.RunContinuationsAsynchronously);

        public Fixture()
        {
            Otp.UserId = User.Id;
            Config = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?>
            { ["Jwt:Key"] = "password-security-test-key-only-at-least-thirty-two-bytes",
                ["Jwt:Issuer"] = "tests", ["Jwt:Audience"] = "tests" }).Build();
            var settings = new SystemConfigurationProvider(Config);
            var users = Stub<IUserRepository>.Create((method, args) => method.Name switch
            {
                "FindByEmailAsync" or "FindByIdAsync" => Task.FromResult<User?>(User),
                "GetRolesAsync" => Task.FromResult(new List<string> { "Family" }),
                "SaveChangesAsync" => Save(),
                "WithCredentialLockAsync" => typeof(Fixture).GetMethod(nameof(Transaction), BindingFlags.NonPublic | BindingFlags.Instance)!
                    .MakeGenericMethod(method.GetGenericArguments()).Invoke(this, [args![1]]),
                _ => throw new NotSupportedException(method.Name)
            });
            var tokens = Stub<IRefreshTokenRepository>.Create((method, args) => method.Name switch
            {
                "FindByTokenAsync" => Task.FromResult(Tokens.FirstOrDefault(t => t.Token == (string)args![0]! && !t.IsDeleted)),
                "RevokeAllForUserAsync" => Revoke(),
                "Add" => Add((RefreshToken)args![0]!),
                "SaveChangesAsync" => Save(),
                _ => throw new NotSupportedException(method.Name)
            });
            var otpRepo = Stub<IOtpRepository>.Create((method, args) => method.Name switch
            {
                "FindActiveAsync" => FindOtp((int)args![2]!),
                "MarkPreviousAsUsedAsync" => Task.CompletedTask,
                "Add" => null,
                "SaveChangesAsync" => Save(),
                _ => throw new NotSupportedException(method.Name)
            });
            Service = new(users, tokens, new JwtService(Config, settings), new OtpService(otpRepo, settings),
                Stub<IEmailService>.Create((_, _) =>
                {
                    Assert.False(_insideTransaction);
                    EmailCalls++;
                    return Task.CompletedTask;
                }),
                new PasswordValidator(settings), Config, NullLogger<AuthService>.Instance,
                Stub<IAvatarUrlResolver>.Create((_, _) => null), settings, Connections,
                Stub<IAuditLogService>.Create((_, _) => null));
        }

        public Task Reset(string password = NewPassword, string code = "123456") => Service.ResetPasswordAsync(new()
            { Email = User.Email, NewPassword = password, OtpCode = code });
        public Task Change() => Service.ChangePasswordAsync(User.Id, new()
            { CurrentPassword = OldPassword, NewPassword = NewPassword });
        public async Task<LoginResponse> Login(string password) =>
            (await Service.LoginAsync(new() { Email = User.Email, Password = password })).Response!;
        public void PauseNextTransaction() { TransactionEntered = NewSignal(); _resume = NewSignal(); }
        public void ResumeTransaction() => _resume!.TrySetResult();

        // Models atomic commit/rollback and per-account exclusion; NOT a SQL lock implementation test.
        private async Task<T> Transaction<T>(Func<User, Task<T>> action)
        {
            await _gate.WaitAsync();
            _insideTransaction = true;
            Transactions++;
            var hash = User.PasswordHash;
            var updated = User.UpdatedAt;
            var failed = User.FailedLoginCount;
            var locked = User.LockedUntilUtc;
            var lastLogin = User.LastLoginAt;
            var otpState = (Otp.IsUsed, Otp.UsedAt, Otp.AttemptCount);
            var tokenState = Tokens.Select(t => (Token: t, t.IsRevoked, t.RevokedAt, t.IsUsed, t.UpdatedAt)).ToArray();
            try
            {
                if (_resume is { } resume)
                {
                    TransactionEntered.TrySetResult();
                    await resume.Task;
                    _resume = null;
                }
                var result = await action(User);
                await Save();
                await Save(); // Commit fault injection, separate from SaveChanges.
                return result;
            }
            catch
            {
                User.PasswordHash = hash; User.UpdatedAt = updated; User.FailedLoginCount = failed;
                User.LockedUntilUtc = locked; User.LastLoginAt = lastLogin;
                (Otp.IsUsed, Otp.UsedAt, Otp.AttemptCount) = otpState;
                Tokens.Clear();
                foreach (var state in tokenState)
                {
                    state.Token.IsRevoked = state.IsRevoked; state.Token.RevokedAt = state.RevokedAt;
                    state.Token.IsUsed = state.IsUsed; state.Token.UpdatedAt = state.UpdatedAt;
                    Tokens.Add(state.Token);
                }
                throw;
            }
            finally { _insideTransaction = false; _gate.Release(); }
        }

        private Task Save()
        {
            SaveCalls++;
            return FailAt == SaveCalls ? Task.FromException(new IOException("Injected transaction failure")) : Task.CompletedTask;
        }
        private Task<OtpCode?> FindOtp(int maxAttempts)
        {
            OtpReads++;
            return Task.FromResult(!Otp.IsUsed && !Otp.IsDeleted && Otp.ExpiresAt > DateTime.UtcNow &&
                Otp.AttemptCount < maxAttempts ? Otp : null);
        }
        private Task Revoke()
        {
            foreach (var token in Tokens.Where(t => !t.IsRevoked && !t.IsDeleted))
            { token.IsRevoked = true; token.RevokedAt = DateTime.UtcNow; }
            return Task.CompletedTask;
        }
        private object? Add(RefreshToken token) { Tokens.Add(token); return null; }
        public RefreshToken AddSession()
        {
            var token = new RefreshToken { Id = Guid.NewGuid(), UserId = User.Id, Token = Guid.NewGuid().ToString(),
                JwtId = Guid.NewGuid().ToString(), ExpiresAt = DateTime.UtcNow.AddDays(1) };
            Tokens.Add(token); return token;
        }

        public async Task<int> ProtectedRequest(string accessToken)
        {
            var services = new ServiceCollection();
            services.AddLogging();
            services.AddSingleton<CareNestDbContext>(new SessionSnapshotDb(User, Tokens));
            services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme).AddJwtBearer(options =>
            {
                options.TokenValidationParameters = new()
                {
                    ValidateIssuerSigningKey = true, IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(Config["Jwt:Key"]!)),
                    ValidateIssuer = true, ValidIssuer = Config["Jwt:Issuer"], ValidateAudience = true,
                    ValidAudience = Config["Jwt:Audience"], ValidateLifetime = true
                };
                options.Events = new() { OnTokenValidated = JwtSessionValidation.ValidateAsync };
            });
            services.AddAuthorization();
            await using var provider = services.BuildServiceProvider();
            var context = new DefaultHttpContext { RequestServices = provider };
            context.Request.Headers.Authorization = $"Bearer {accessToken}";
            context.SetEndpoint(new Endpoint(_ => Task.CompletedTask, new EndpointMetadataCollection(new AuthorizeAttribute()), "protected"));
            var authorization = new AuthorizationMiddleware(_ => { context.Response.StatusCode = 204; return Task.CompletedTask; },
                provider.GetRequiredService<IAuthorizationPolicyProvider>());
            var authentication = new AuthenticationMiddleware(authorization.Invoke, provider.GetRequiredService<IAuthenticationSchemeProvider>());
            await authentication.Invoke(context);
            return context.Response.StatusCode;
        }
    }
}
