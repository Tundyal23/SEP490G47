using CareNest_API.DTOs.Auth;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using CareNest_API.Validations;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging.Abstractions;

namespace CareNest_API.Tests;

// Audit regressions: these assert the security boundary, not the current defect.
// All users, OTPs and repositories are in memory; no email, HTTP or database calls.
public class AuditAuthenticationRegressionTests
{
    [Fact]
    public async Task PasswordResetMustRevokePreviouslyIssuedSessions()
    {
        var fixture = new Fixture(1);
        await fixture.Service.ResetPasswordAsync(new ResetPasswordRequest
        {
            Email = fixture.User.Email,
            OtpCode = "123456",
            NewPassword = "AuditOnly123!"
        });

        Assert.True(fixture.Revocations > 0,
            "AUD-AUTH-01: password changed but no existing refresh sessions were revoked.");
    }

    [Fact]
    public async Task PasswordResetMustAuditSuccessWithoutRecordingPassword()
    {
        var fixture = new Fixture(1);
        await fixture.Service.ResetPasswordAsync(new ResetPasswordRequest
        {
            Email = fixture.User.Email,
            OtpCode = "123456",
            NewPassword = "AuditOnly123!"
        });

        Assert.Equal("Account.PasswordResetByOtp", fixture.AuditAction);
        Assert.Equal(fixture.User.Id, fixture.AuditActor);
        Assert.Equal(fixture.User.Id, fixture.AuditTarget);
        Assert.DoesNotContain("AuditOnly123!", fixture.AuditDetails ?? string.Empty);
    }

    [Theory]
    [InlineData(2)] // Inactive
    [InlineData(4)] // Banned
    public async Task EmailVerificationMustNotReactivateAnAccountDisabledAfterOtpIssue(int status)
    {
        var fixture = new Fixture(status);
        var exception = await Record.ExceptionAsync(() => fixture.Service.VerifyEmailAsync(
            new VerifyEmailRequest { Email = fixture.User.Email, OtpCode = "123456" }));

        Assert.True(exception is null or InvalidOperationException or UnauthorizedAccessException);
        Assert.Equal(status, fixture.User.Status);
    }

    private sealed class Fixture
    {
        public User User { get; }
        public int Revocations { get; private set; }
        public string? AuditAction { get; private set; }
        public Guid? AuditActor { get; private set; }
        public Guid? AuditTarget { get; private set; }
        public string? AuditDetails { get; private set; }
        public AuthService Service { get; }

        public Fixture(int status)
        {
            User = new User
            {
                Id = Guid.NewGuid(), Email = "audit@example.invalid", Status = status,
                EmailConfirmed = false, PasswordHash = "unused-test-only"
            };
            var users = Stub<IUserRepository>.Create((method, args) => method.Name switch
            {
                "FindByEmailAsync" => Task.FromResult<User?>(User),
                "WithCredentialLockAsync" => typeof(Fixture).GetMethod(nameof(Locked), System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.Instance)!
                    .MakeGenericMethod(method.GetGenericArguments()).Invoke(this, [args![1]]),
                "SaveChangesAsync" => Task.CompletedTask,
                _ => throw new NotSupportedException(method.Name)
            });
            var tokens = Stub<IRefreshTokenRepository>.Create((method, args) => method.Name switch
            {
                "RevokeAllForUserAsync" => Revoke(),
                "SaveChangesAsync" => Task.CompletedTask,
                _ => throw new NotSupportedException(method.Name)
            });
            var otp = Stub<IOtpService>.Create((method, _) => method.Name == "ValidateAsync"
                ? Task.FromResult<OtpCode?>(new OtpCode { UserId = User.Id, Email = User.Email })
                : throw new NotSupportedException(method.Name));
            var settings = Stub<ISystemConfigurationProvider>.Create((_, args) => args![1]);
            Service = new AuthService(users, tokens,
                Stub<IJwtService>.Create((method, _) => throw new NotSupportedException(method.Name)),
                otp, Stub<IEmailService>.Create((method, _) => throw new NotSupportedException(method.Name)),
                new PasswordValidator(settings), new ConfigurationBuilder().Build(),
                NullLogger<AuthService>.Instance,
                Stub<IAvatarUrlResolver>.Create((method, _) => throw new NotSupportedException(method.Name)),
                settings, new SessionConnectionRegistry(),
                Stub<IAuditLogService>.Create((method, args) =>
                {
                    AuditActor = (Guid)args![0]!;
                    AuditAction = (string)args[1]!;
                    AuditTarget = (Guid)args[3]!;
                    AuditDetails = System.Text.Json.JsonSerializer.Serialize(args[5]);
                    return null;
                }));
        }

        private readonly SemaphoreSlim credentialLock = new(1, 1);
        private async Task<T> Locked<T>(Func<User, Task<T>> action)
        {
            await credentialLock.WaitAsync();
            var hash = User.PasswordHash;
            var updated = User.UpdatedAt;
            var revocations = Revocations;
            try { return await action(User); }
            catch
            {
                User.PasswordHash = hash;
                User.UpdatedAt = updated;
                Revocations = revocations;
                throw;
            }
            finally { credentialLock.Release(); }
        }

        private Task Revoke() { Revocations++; return Task.CompletedTask; }
    }
}
