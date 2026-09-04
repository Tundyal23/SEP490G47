using CareNest_API.DTOs.Auth;

namespace CareNest_API.Services.Interfaces;
    public interface IAuthService
    {
    Task RegisterAsync(RegisterRequest request);
    Task<(LoginResponse? Response, bool IsPending)> LoginAsync(LoginRequest request);

    Task<LoginResponse> RefreshTokenAsync(RefreshTokenRequest request);

    Task<LoginResponse> GoogleLoginAsync(GoogleLoginRequest request);

    Task ChangePasswordAsync(Guid userId, ChangePasswordRequest request);

    Task<(bool success, string message)> ForgotPasswordAsync(string email);

    Task ResetPasswordAsync(ResetPasswordRequest request);

    Task VerifyEmailAsync(VerifyEmailRequest request);

    Task ResendVerifyEmailAsync(string email);

    Task LogoutAsync(string refreshToken);

    Task<LoginResponse> SetRoleAsync(Guid userId, string role);

}

