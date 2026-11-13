namespace CareNest_API.Helpers;

public sealed record SystemConfigurationDefinition(
    string Key,
    string Group,
    string DataType,
    string Description,
    string DefaultValue,
    int SortOrder,
    int? Minimum = null,
    int? Maximum = null);

public static class SystemConfigurationRegistry
{
    public static readonly IReadOnlyList<SystemConfigurationDefinition> Definitions =
    [
        new("Jwt.AccessTokenMinutes", "JWT & Session", "Integer", "Thời hạn access token (phút).", "30", 10, 5, 120),
        new("Auth.RefreshTokenDays", "JWT & Session", "Integer", "Thời hạn refresh token (ngày).", "7", 20, 1, 90),
        new("Auth.OtpExpirationMinutes", "OTP", "Integer", "Thời hạn hiệu lực của OTP (phút).", "10", 30, 1, 30),
        new("Auth.MaxOtpAttempts", "OTP", "Integer", "Số lần tối đa có thể nhập sai OTP.", "5", 40, 3, 10),
        new("Auth.SupportOtpResendCooldownSeconds", "OTP", "Integer", "Thời gian chờ Customer Support gửi lại OTP (giây).", "60", 50, 10, 3600),
        new("PasswordPolicy.MinLength", "Password Policy", "Integer", "Độ dài mật khẩu tối thiểu.", "8", 60, 8, 64),
        new("PasswordPolicy.RequireDigit", "Password Policy", "Boolean", "Yêu cầu mật khẩu chứa chữ số.", "true", 70),
        new("PasswordPolicy.RequireUppercase", "Password Policy", "Boolean", "Yêu cầu mật khẩu chứa chữ hoa.", "true", 80),
        new("PasswordPolicy.RequireLowercase", "Password Policy", "Boolean", "Yêu cầu mật khẩu chứa chữ thường.", "true", 90),
        new("PasswordPolicy.RequireSpecialChar", "Password Policy", "Boolean", "Yêu cầu mật khẩu chứa ký tự đặc biệt.", "true", 100),
        new("Login.MaxFailedAttempts", "Login Protection", "Integer", "Số lần đăng nhập sai trước khi khóa tạm thời.", "5", 110, 3, 10),
        new("Login.LockoutMinutes", "Login Protection", "Integer", "Thời gian khóa tạm thời sau khi đăng nhập sai (phút).", "15", 120, 1, 1440),
        new("Email.FromName", "Email", "String", "Tên người gửi hiển thị trong email.", "CareNest", 130),
        new("Email.FromEmail", "Email", "Email", "Địa chỉ người gửi hiển thị trong email.", "noreply@carenest.com", 140)
    ];

    public static bool TryGet(string key, out SystemConfigurationDefinition? definition)
    {
        definition = Definitions.FirstOrDefault(item =>
            string.Equals(item.Key, key?.Trim(), StringComparison.OrdinalIgnoreCase));
        return definition != null;
    }
}
