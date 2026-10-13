using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CustomerSupportLoginAssistanceService(
    ICustomerSupportLoginAssistanceRepository repository,
    IOtpService otpService,
    IEmailService emailService,
    IAuditLogService auditLogService,
    ISystemConfigurationProvider configurationProvider) : ICustomerSupportLoginAssistanceService
{
    public async Task<CustomerSupportLoginAssistanceResponse> GetLoginAssistanceAsync(
        Guid customerUserId,
        Guid supportUserId)
    {
        var customer = await GetCustomerOrThrowAsync(customerUserId);
        var canResendVerificationOtp = CanResendVerificationOtp(customer);
        var canSendPasswordResetOtp = CanSendPasswordResetOtp(customer);

        auditLogService.Record(
            supportUserId,
            CustomerSupportLoginAssistanceAuditActions.LoginAssistanceViewed,
            "User",
            customer.Id,
            newValue: new
            {
                accountStatus = GetAccountStatusName(customer.Status),
                authProvider = GetAuthProviderName(customer.AuthProvider)
            });
        await repository.SaveChangesAsync();

        return new CustomerSupportLoginAssistanceResponse
        {
            CustomerUserId = customer.Id,
            FullName = $"{customer.FirstName} {customer.LastName}".Trim(),
            MaskedEmail = MaskEmail(customer.Email),
            Roles = customer.UserRoles
                .Where(userRole => !userRole.IsDeleted && !userRole.Role.IsDeleted)
                .Select(userRole => userRole.Role.Name)
                .OrderBy(role => role)
                .ToList(),
            AccountStatus = GetAccountStatusName(customer.Status),
            AccountStatusLabel = GetAccountStatusLabel(customer.Status),
            AuthProvider = GetAuthProviderName(customer.AuthProvider),
            EmailConfirmed = customer.EmailConfirmed,
            LastLoginAt = customer.LastLoginAt,
            CanResendVerificationOtp = canResendVerificationOtp,
            CanSendPasswordResetOtp = canSendPasswordResetOtp
        };
    }

    public Task<CustomerSupportOtpAssistanceResponse> ResendVerificationOtpAsync(
        Guid customerUserId,
        Guid supportUserId,
        CustomerSupportOtpAssistanceRequest request) =>
        SendOtpAsync(
            customerUserId,
            supportUserId,
            request,
            OtpPurpose.VerifyEmail,
            CustomerSupportLoginAssistanceAuditActions.VerificationOtpResent,
            "verification_otp_resent",
            "Mã OTP xác thực email mới đã được gửi đến khách hàng.");

    public Task<CustomerSupportOtpAssistanceResponse> SendPasswordResetOtpAsync(
        Guid customerUserId,
        Guid supportUserId,
        CustomerSupportOtpAssistanceRequest request) =>
        SendOtpAsync(
            customerUserId,
            supportUserId,
            request,
            OtpPurpose.ForgotPassword,
            CustomerSupportLoginAssistanceAuditActions.PasswordResetOtpSent,
            "password_reset_otp_sent",
            "Mã OTP đặt lại mật khẩu đã được gửi đến khách hàng.");

    private async Task<CustomerSupportOtpAssistanceResponse> SendOtpAsync(
        Guid customerUserId,
        Guid supportUserId,
        CustomerSupportOtpAssistanceRequest request,
        OtpPurpose purpose,
        string auditAction,
        string action,
        string successMessage)
    {
        var customer = await GetCustomerOrThrowAsync(customerUserId);
        var reason = request.Reason?.Trim();
        if (string.IsNullOrWhiteSpace(reason))
            throw new InvalidOperationException("Lý do hỗ trợ là bắt buộc.");

        if (request.CustomerSupportRequestId.HasValue &&
            !await repository.CustomerSupportRequestBelongsToCustomerAsync(request.CustomerSupportRequestId.Value, customer.Id))
        {
            throw new InvalidOperationException("Yêu cầu hỗ trợ không thuộc về khách hàng này hoặc không tồn tại.");
        }

        ValidateOtpEligibility(customer, purpose);
        await EnsureCooldownAsync(customer.Id, purpose);

        try
        {
            var code = await otpService.GenerateAsync(customer.Email, purpose, customer.Id);
            await emailService.SendOtpEmailAsync(customer.Email, code, purpose.ToString());
        }
        catch
        {
            throw new InvalidOperationException("Không thể gửi OTP lúc này. Vui lòng thử lại sau.");
        }

        auditLogService.Record(
            supportUserId,
            auditAction,
            "User",
            customer.Id,
            newValue: new
            {
                reason,
                customerSupportRequestId = request.CustomerSupportRequestId,
                otpPurpose = purpose.ToString()
            });
        await repository.SaveChangesAsync();

        return new CustomerSupportOtpAssistanceResponse
        {
            CustomerUserId = customer.Id,
            Action = action,
            MaskedEmail = MaskEmail(customer.Email),
            ExpiresAt = DateTime.UtcNow.AddMinutes(configurationProvider.GetInt("Auth.OtpExpirationMinutes", 10)),
            Message = successMessage
        };
    }

    private async Task<User> GetCustomerOrThrowAsync(Guid customerUserId)
    {
        var customer = await repository.GetCustomerWithRolesAsync(customerUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy khách hàng.");
        if (!HasCustomerRole(customer))
            throw new InvalidOperationException("Chỉ hỗ trợ đăng nhập cho tài khoản Family hoặc Caregiver.");

        return customer;
    }

    private async Task EnsureCooldownAsync(Guid customerUserId, OtpPurpose purpose)
    {
        var latestCreatedAt = await repository.GetLatestOtpCreatedAtAsync(customerUserId, purpose);
        if (!latestCreatedAt.HasValue)
            return;

        var cooldown = TimeSpan.FromSeconds(
            configurationProvider.GetInt("Auth.SupportOtpResendCooldownSeconds", 60));
        var remaining = latestCreatedAt.Value.Add(cooldown) - DateTime.UtcNow;
        if (remaining <= TimeSpan.Zero)
            return;

        var remainingSeconds = Math.Max(1, (int)Math.Ceiling(remaining.TotalSeconds));
        throw new InvalidOperationException($"Vui lòng chờ {remainingSeconds} giây trước khi gửi lại OTP.");
    }

    private static void ValidateOtpEligibility(User customer, OtpPurpose purpose)
    {
        if (customer.AuthProvider == (int)AuthProvider.Google)
            throw new InvalidOperationException("Tài khoản này đăng nhập bằng Google. Vui lòng hướng dẫn khách hàng đăng nhập qua Google.");

        if (customer.Status is (int)UserStatus.Inactive or (int)UserStatus.Banned)
            throw new InvalidOperationException("Tài khoản hiện không hoạt động. Customer Support không có quyền mở khóa tài khoản.");

        if (purpose == OtpPurpose.VerifyEmail && customer.EmailConfirmed)
            throw new InvalidOperationException("Email của khách hàng đã được xác thực.");
    }

    private static bool CanResendVerificationOtp(User customer) =>
        customer.AuthProvider == (int)AuthProvider.Email &&
        !customer.EmailConfirmed &&
        customer.Status is not (int)UserStatus.Inactive and not (int)UserStatus.Banned;

    private static bool CanSendPasswordResetOtp(User customer) =>
        customer.AuthProvider == (int)AuthProvider.Email &&
        customer.Status is not (int)UserStatus.Inactive and not (int)UserStatus.Banned;

    private static bool HasCustomerRole(User user) => user.UserRoles.Any(userRole =>
        !userRole.IsDeleted && !userRole.Role.IsDeleted &&
        (userRole.Role.Name == "Family" || userRole.Role.Name == "Caregiver"));

    private static string GetAuthProviderName(int provider) =>
        provider == (int)AuthProvider.Google ? "google" : "email";

    private static string GetAccountStatusName(int status) => status switch
    {
        (int)UserStatus.Active => "active",
        (int)UserStatus.Inactive => "inactive",
        (int)UserStatus.Pending => "pending",
        (int)UserStatus.Banned => "banned",
        _ => "unknown"
    };

    private static string GetAccountStatusLabel(int status) => status switch
    {
        (int)UserStatus.Active => "Đang hoạt động",
        (int)UserStatus.Inactive => "Đã khóa",
        (int)UserStatus.Pending => "Chờ xác thực",
        (int)UserStatus.Banned => "Bị cấm",
        _ => "Không xác định"
    };

    private static string MaskEmail(string email)
    {
        var separatorIndex = email.IndexOf('@');
        if (separatorIndex <= 0)
            return "***";

        var localPart = email[..separatorIndex];
        var visiblePart = localPart.Length <= 2 ? localPart[..1] : localPart[..2];
        return $"{visiblePart}***{email[separatorIndex..]}";
    }
}
