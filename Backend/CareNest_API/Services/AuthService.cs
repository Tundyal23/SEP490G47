using CareNest_API.DTOs.Auth;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using CareNest_API.Validations;
using Google.Apis.Auth;
using Microsoft.AspNetCore.Identity;
using System.Text.RegularExpressions;

namespace CareNest_API.Services;
    public class AuthService : IAuthService
    {
        private readonly IUserRepository _userRepo;
        private readonly IRefreshTokenRepository _tokenRepo;
        private readonly IJwtService _jwt;
        private readonly IOtpService _otp;
        private readonly IEmailService _email;
        private readonly PasswordValidator _pwdValidator;
        private readonly IConfiguration _config;
        private readonly ILogger<AuthService> _logger;
        private readonly IAvatarUrlResolver _avatarUrlResolver;
        private readonly ISystemConfigurationProvider _configurationProvider;
        private readonly SessionConnectionRegistry _sessionConnections;
        private readonly IAuditLogService _audit;

        public AuthService(
            IUserRepository userRepo,
            IRefreshTokenRepository tokenRepo,
            IJwtService jwt,
            IOtpService otp,
            IEmailService email,
            PasswordValidator pwdValidator,
            IConfiguration config,
            ILogger<AuthService> logger,
            IAvatarUrlResolver avatarUrlResolver,
            ISystemConfigurationProvider configurationProvider,
            SessionConnectionRegistry sessionConnections,
            IAuditLogService audit)
        {
            _userRepo = userRepo;
            _tokenRepo = tokenRepo;
            _jwt = jwt;
            _otp = otp;
            _email = email;
            _pwdValidator = pwdValidator;
            _config = config;
            _logger = logger;
            _avatarUrlResolver = avatarUrlResolver;
            _configurationProvider = configurationProvider;
            _sessionConnections = sessionConnections;
            _audit = audit;
        }

        public async Task RegisterAsync(RegisterRequest request)
        {
            if (!string.IsNullOrWhiteSpace(request.Role) &&
                !SystemRoles.Public.Contains(request.Role.Trim(), StringComparer.OrdinalIgnoreCase))
                throw new InvalidOperationException("Chỉ có thể đăng ký vai trò Family hoặc Caregiver.");

            var existing = await _userRepo.FindByEmailAsync(request.Email);
            if (existing != null)
            {
                if (existing.Status == (int)UserStatus.Pending && existing.AuthProvider == (int)AuthProvider.Email)
                {
                    await ReRegisterPendingUserAsync(existing);
                    return;
                }

                var msg = existing.AuthProvider == (int)AuthProvider.Google
                    ? "Email này đã đăng ký bằng Google. Vui lòng đăng nhập bằng Google."
                    : "Email đã được đăng ký.";
                throw new InvalidOperationException(msg);
            }

            ValidatePasswordOrThrow(request.Password);

            var normalizedPhone = NormalizePhoneNumber(request.PhoneNumber);
            if (!string.IsNullOrWhiteSpace(normalizedPhone) && !IsValidPhoneNumber(normalizedPhone))
                throw new InvalidOperationException("Số điện thoại phải gồm 10 chữ số và bắt đầu bằng 0.");

            if (!string.IsNullOrWhiteSpace(normalizedPhone) && await _userRepo.IsPhoneInUseAsync(normalizedPhone))
                throw new InvalidOperationException("Số điện thoại đã được đăng ký.");

            var user = new User
            {
                Id = Guid.NewGuid(),
                Email = request.Email,
                PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.Password),
                FirstName = request.FirstName,
                LastName = request.LastName,
                PhoneNumber = normalizedPhone,
                AuthProvider = (int)AuthProvider.Email,
                Status = (int)UserStatus.Pending,
                CreatedAt = DateTime.UtcNow
            };

            _userRepo.Add(user);

            if (!string.IsNullOrWhiteSpace(request.Role))
                await _userRepo.AssignRoleAsync(user.Id, request.Role.Trim());

            await _userRepo.SaveChangesAsync();
            await TrySendOtpEmailAsync(user.Email, user.Id, OtpPurpose.VerifyEmail);
        }


        public async Task<(LoginResponse? Response, bool IsPending)> LoginAsync(LoginRequest request)
        {
            var user = await _userRepo.FindByEmailAsync(request.Email);
            if (user == null || string.IsNullOrEmpty(user.PasswordHash))
                throw new UnauthorizedAccessException("Email hoặc mật khẩu không đúng.");

            // Commit failed-login counters too; throw authentication failures after the transaction.
            var result = await _userRepo.WithCredentialLockAsync(user.Id, async locked =>
            {
                try { return (Result: await LoginCoreAsync(locked, request), Error: (UnauthorizedAccessException?)null); }
                catch (UnauthorizedAccessException ex) { return (Result: (Response: (LoginResponse?)null, IsPending: false), Error: ex); }
            });
            if (result.Error != null) throw result.Error;
            // SMTP must not hold a database account lock while waiting on the mail server.
            if (result.Result.IsPending)
                await TrySendOtpEmailAsync(user.Email, user.Id, OtpPurpose.VerifyEmail);
            return result.Result;
        }

        private async Task<(LoginResponse? Response, bool IsPending)> LoginCoreAsync(User user, LoginRequest request)
        {
            if (!string.Equals(user.Email, request.Email, StringComparison.OrdinalIgnoreCase) ||
                string.IsNullOrEmpty(user.PasswordHash) || user.IsDeleted)
                throw new UnauthorizedAccessException("Email hoặc mật khẩu không đúng.");

            var nowUtc = DateTime.UtcNow;
            if (user.LockedUntilUtc.HasValue && user.LockedUntilUtc.Value > nowUtc)
                throw new UnauthorizedAccessException("Tài khoản đang bị khóa tạm thời do đăng nhập sai quá nhiều lần.");

            if (user.LockedUntilUtc.HasValue)
            {
                user.LockedUntilUtc = null;
                user.FailedLoginCount = 0;
            }

            if (!BCrypt.Net.BCrypt.Verify(request.Password, user.PasswordHash))
            {
                await RegisterFailedLoginAsync(user, nowUtc);
                throw new UnauthorizedAccessException("Email hoặc mật khẩu không đúng.");
            }

            if (user.FailedLoginCount > 0 || user.LockedUntilUtc.HasValue)
            {
                user.FailedLoginCount = 0;
                user.LockedUntilUtc = null;
            }

            if (user.Status == (int)UserStatus.Pending)
            {
                return (null, true);
            }

            if (user.Status == (int)UserStatus.Banned)
                throw new UnauthorizedAccessException("Tài khoản đã bị khóa. Vui lòng liên hệ hỗ trợ.");

            if (user.Status == (int)UserStatus.Inactive)
                throw new UnauthorizedAccessException("Tài khoản đã bị vô hiệu hóa.");

            if (user.Status != (int)UserStatus.Active)
                throw new UnauthorizedAccessException("Tài khoản không thể đăng nhập.");

            user.LastLoginAt = nowUtc;
            await _userRepo.SaveChangesAsync();

            return (await BuildLoginResponseAsync(user, revokeExisting: true), false);
        }

        public async Task<LoginResponse> RefreshTokenAsync(RefreshTokenRequest request)
        {
            var (userId, jwtId) = _jwt.GetTokenClaims(request.AccessToken);
            if (userId == null || jwtId == null)
                throw new UnauthorizedAccessException("Token không hợp lệ.");

            _ = await _userRepo.FindByIdAsync(userId.Value)
                ?? throw new UnauthorizedAccessException("Người dùng không tồn tại.");
            return await _userRepo.WithCredentialLockAsync(userId.Value, user =>
                RefreshTokenCoreAsync(request, user, jwtId));
        }

        private async Task<LoginResponse> RefreshTokenCoreAsync(RefreshTokenRequest request, User user, string jwtId)
        {
            var stored = await _tokenRepo.FindByTokenAsync(request.RefreshToken);
            if (stored == null
                || stored.UserId != user.Id
                || stored.JwtId != jwtId
                || stored.IsRevoked
                || stored.IsUsed
                || stored.ExpiresAt < DateTime.UtcNow)
                throw new UnauthorizedAccessException("Refresh token không hợp lệ hoặc đã hết hạn.");

            if (user.Status == (int)UserStatus.Banned)
                throw new UnauthorizedAccessException("Tài khoản đã bị khóa.");

            if (user.Status == (int)UserStatus.Inactive)
                throw new UnauthorizedAccessException("Tài khoản đã bị vô hiệu hóa.");

            if (user.LockedUntilUtc.HasValue && user.LockedUntilUtc.Value > DateTime.UtcNow)
                throw new UnauthorizedAccessException("Tài khoản đang bị khóa tạm thời.");

            stored.IsUsed = true;
            stored.UpdatedAt = DateTime.UtcNow;

            var response = await BuildLoginResponseAsync(user);
            await _tokenRepo.SaveChangesAsync();

            return response;
        }

        public async Task<LoginResponse> GoogleLoginAsync(GoogleLoginRequest request)
        {
            var payload = await ValidateGoogleTokenAsync(request.IdToken);
            return await ProcessGoogleLoginAsync(payload);
        }

        protected virtual async Task<GoogleJsonWebSignature.Payload> ValidateGoogleTokenAsync(string idToken)
        {
            var clientId = _config["Google:ClientId"]?.Trim();
            if (string.IsNullOrWhiteSpace(clientId) || clientId == "your-google-client-id")
                throw new InvalidOperationException("Google Login chưa được cấu hình trên máy chủ.");

            var payload = await GoogleJsonWebSignature.ValidateAsync(idToken, new GoogleJsonWebSignature.ValidationSettings
            {
                Audience = new[] { clientId }
            });

            if (!payload.EmailVerified || string.IsNullOrWhiteSpace(payload.Email) || string.IsNullOrWhiteSpace(payload.Subject))
                throw new InvalidOperationException("Tài khoản Google chưa xác thực email hoặc token không hợp lệ.");

            return payload;
        }

        public async Task ChangePasswordAsync(Guid userId, ChangePasswordRequest request)
        {
            ValidatePasswordOrThrow(request.NewPassword);
            var connections = await _userRepo.WithCredentialLockAsync(userId, async user =>
            {
                if (string.IsNullOrEmpty(user.PasswordHash))
                    throw new InvalidOperationException("Tài khoản Google không sử dụng mật khẩu.");
                if (!BCrypt.Net.BCrypt.Verify(request.CurrentPassword, user.PasswordHash))
                    throw new UnauthorizedAccessException("Mật khẩu hiện tại không đúng.");
                await UpdatePasswordAsync(user, BCrypt.Net.BCrypt.HashPassword(request.NewPassword));
                return _sessionConnections.Capture(user.Id);
            });
            _sessionConnections.Abort(connections);
        }

        public async Task<(bool success, string message)> ForgotPasswordAsync(string email)
        {
            email = NormalizeEmail(email);
            if (!IsValidEmail(email))
                return (false, "Email không hợp lệ.");

            var user = await _userRepo.FindByEmailAsync(email);
            if (user == null)
                return (false, "Email chưa được đăng ký.");

            if (string.IsNullOrEmpty(user.PasswordHash))
                return (false, "Tài khoản này đăng nhập bằng Google. Vui lòng đăng nhập bằng Google.");

            try
            {
                var code = await _otp.GenerateAsync(email, OtpPurpose.ForgotPassword, user.Id);
                await _email.SendOtpEmailAsync(email, code, "ForgotPassword");
                return (true, "Mã OTP đã được gửi đến email của bạn.");
            }
            catch
            {
                return (false, "Không thể gửi email lúc này. Vui lòng thử lại sau.");
            }
        }

        public async Task ResetPasswordAsync(ResetPasswordRequest request)
        {
            request.Email = NormalizeEmail(request.Email);
            if (!IsValidEmail(request.Email))
                throw new InvalidOperationException("Email không hợp lệ.");

            ValidatePasswordOrThrow(request.NewPassword);
            var user = await _userRepo.FindByEmailAsync(request.Email)
                ?? throw new InvalidOperationException("Người dùng không tồn tại.");
            var reset = await _userRepo.WithCredentialLockAsync(user.Id, async locked =>
            {
                if (!string.Equals(locked.Email, request.Email, StringComparison.OrdinalIgnoreCase))
                    throw new InvalidOperationException("Người dùng không tồn tại.");
                if (string.IsNullOrEmpty(locked.PasswordHash))
                    throw new InvalidOperationException("Tài khoản Google không sử dụng mật khẩu.");
                var otp = await _otp.ValidateAsync(request.Email, request.OtpCode, OtpPurpose.ForgotPassword);
                // A rejected code must still commit its failed-attempt counter.
                if (otp == null) return (Success: false, Connections: (IReadOnlyList<SessionConnectionRegistry.Connection>)[]);
                _audit.Record(locked.Id, "Account.PasswordResetByOtp", "User", locked.Id,
                    newValue: new { method = "ForgotPasswordOtp", sessionsRevoked = true });
                await UpdatePasswordAsync(locked, BCrypt.Net.BCrypt.HashPassword(request.NewPassword));
                return (Success: true, Connections: _sessionConnections.Capture(locked.Id));
            });
            if (!reset.Success) throw new InvalidOperationException("Mã OTP không hợp lệ hoặc đã hết hạn.");
            _sessionConnections.Abort(reset.Connections);
        }

        public async Task VerifyEmailAsync(VerifyEmailRequest request)
        {
            var otp = await _otp.ValidateAsync(request.Email, request.OtpCode, OtpPurpose.VerifyEmail)
                ?? throw new InvalidOperationException("Mã OTP không hợp lệ hoặc đã hết hạn.");

            var user = await _userRepo.FindByEmailAsync(request.Email)
                ?? throw new InvalidOperationException("Người dùng không tồn tại.");

            user.EmailConfirmed = true;
            if (user.Status == (int)UserStatus.Pending)
                user.Status = (int)UserStatus.Active;
            user.UpdatedAt = DateTime.UtcNow;
            await _userRepo.SaveChangesAsync();
        }

        public async Task ResendVerifyEmailAsync(string email)
        {
            var user = await _userRepo.FindByEmailAsync(email);
            if (user == null || user.EmailConfirmed || user.AuthProvider == (int)AuthProvider.Google)
                return;

            var code = await _otp.GenerateAsync(user.Email, OtpPurpose.VerifyEmail, user.Id);
            await _email.SendOtpEmailAsync(user.Email, code, "VerifyEmail");
        }

        public async Task LogoutAsync(string refreshToken)
        {
            var token = await _tokenRepo.FindByTokenAsync(refreshToken);
            if (token == null) return;

            await _tokenRepo.RevokeAllForUserAsync(token.UserId);
            await _tokenRepo.SaveChangesAsync();
        }

        public async Task<LoginResponse> SetRoleAsync(Guid userId, string role)
        {
            role = SystemRoles.Normalize(role) ?? string.Empty;
            if (!SystemRoles.Public.Contains(role, StringComparer.OrdinalIgnoreCase))
                throw new InvalidOperationException("Vai trò không hợp lệ. Chỉ chấp nhận Family hoặc Caregiver.");

            return await _userRepo.WithRoleSelectionLockAsync(userId, async user =>
            {
                if (!user.EmailConfirmed || user.Status != (int)UserStatus.Active)
                    throw new InvalidOperationException("Vui lòng xác thực email và sử dụng tài khoản đang hoạt động.");

                var existingRoles = (await _userRepo.GetRolesAsync(userId))
                    .Where(static r => !string.IsNullOrWhiteSpace(r))
                    .ToList();

                if (existingRoles.Any(existing => !SystemRoles.Public.Contains(existing, StringComparer.OrdinalIgnoreCase)))
                    throw new InvalidOperationException("Vai trò nội bộ không thể thay đổi qua bước chọn vai trò.");
                if (existingRoles.Distinct(StringComparer.OrdinalIgnoreCase).Count() > 1)
                    throw new InvalidOperationException("Tài khoản có nhiều vai trò công khai. Vui lòng liên hệ quản trị viên.");

                var existingOnboardingRole = existingRoles.FirstOrDefault(r =>
                    string.Equals(r, "Family", StringComparison.OrdinalIgnoreCase) ||
                    string.Equals(r, "Caregiver", StringComparison.OrdinalIgnoreCase));

                if (!string.IsNullOrWhiteSpace(existingOnboardingRole))
                {
                    // Idempotent: đã có sẵn role này thì chỉ trả token mới.
                    if (string.Equals(existingOnboardingRole, role, StringComparison.OrdinalIgnoreCase))
                        return await BuildLoginResponseAsync(user);

                    throw new InvalidOperationException(
                        $"Tài khoản đã được gán vai trò {existingOnboardingRole}, không thể chọn lại vai trò khác.");
                }

                await _userRepo.AssignRoleAsync(userId, role);
                await _userRepo.SaveChangesAsync();

                // Trả về token mới chứa role đã cập nhật
                return await BuildLoginResponseAsync(user);
            });
        }

        private async Task ReRegisterPendingUserAsync(User existing)
        {
            // Không overwrite bất kỳ dữ liệu nào — chỉ gửi lại OTP xác thực.
            // Việc thay đổi thông tin chỉ được phép sau khi email đã được xác thực.
            await TrySendOtpEmailAsync(existing.Email, existing.Id, OtpPurpose.VerifyEmail);
        }

        private async Task<LoginResponse> ProcessGoogleLoginAsync(GoogleJsonWebSignature.Payload payload)
        {
            var user = await _userRepo.FindByEmailAsync(payload.Email);

            if (user?.AuthProvider == (int)AuthProvider.Email)
                throw new InvalidOperationException("Email này đã đăng ký bằng mật khẩu. Vui lòng đăng nhập bằng email.");

            if (user?.AuthProvider == (int)AuthProvider.Google &&
                !string.IsNullOrWhiteSpace(user.GoogleId) &&
                user.GoogleId != payload.Subject)
                throw new InvalidOperationException("Tài khoản Google không khớp với tài khoản đã đăng ký.");

            if (user == null)
            {
                user = new User
                {
                    Id = Guid.NewGuid(),
                    Email = payload.Email,
                    FirstName = payload.GivenName ?? "",
                    LastName = payload.FamilyName ?? "",
                    AvatarUrl = payload.Picture,
                    GoogleId = payload.Subject,
                    AuthProvider = (int)AuthProvider.Google,
                    EmailConfirmed = true,
                    Status = (int)UserStatus.Active,
                    CreatedAt = DateTime.UtcNow
                };
                _userRepo.Add(user);
            }
            else if (string.IsNullOrWhiteSpace(user.GoogleId))
            {
                user.GoogleId = payload.Subject;
            }

            user.LastLoginAt = DateTime.UtcNow;
            await _userRepo.SaveChangesAsync();

            return await BuildLoginResponseAsync(user, revokeExisting: true);
        }

        private async Task<LoginResponse> BuildLoginResponseAsync(User user, bool revokeExisting = false)
        {
            if (revokeExisting)
                await _tokenRepo.RevokeAllForUserAsync(user.Id);

            var roles = await _userRepo.GetRolesAsync(user.Id);
            var (accessToken, expiresAt, jwtId) = _jwt.GenerateAccessToken(user, roles);
            var refreshToken = _jwt.GenerateRefreshToken();
            var firstName = user.FirstName ?? string.Empty;
            var lastName = user.LastName ?? string.Empty;
            var email = user.Email ?? string.Empty;

            _tokenRepo.Add(new RefreshToken
            {
                Id = Guid.NewGuid(),
                UserId = user.Id,
                Token = refreshToken,
                JwtId = jwtId,
                ExpiresAt = DateTime.UtcNow.AddDays(_configurationProvider.GetInt("Auth.RefreshTokenDays", 7)),
                CreatedAt = DateTime.UtcNow
            });
            await _tokenRepo.SaveChangesAsync();

            return new LoginResponse
            {
                AccessToken = accessToken,
                RefreshToken = refreshToken,
                ExpiresAt = expiresAt,
                User = new UserDto
                {
                    Id = user.Id,
                    Email = email,
                    FirstName = firstName,
                    LastName = lastName,
                    AvatarUrl = _avatarUrlResolver.Resolve(user.AvatarUrl),
                    EmailConfirmed = user.EmailConfirmed,
                    AuthProvider = user.AuthProvider == (int)AuthProvider.Google ? "google" : "email",
                    Roles = roles.Where(static r => !string.IsNullOrWhiteSpace(r)).ToList()
                }
            };
        }

        private void ValidatePasswordOrThrow(string password)
        {
            var (isValid, errors) = _pwdValidator.Validate(password);
            if (!isValid)
                throw new InvalidOperationException(string.Join(" ", errors));
        }

        private static string? NormalizePhoneNumber(string? phoneNumber) =>
        string.IsNullOrWhiteSpace(phoneNumber) ? null : phoneNumber.Trim();

        private static bool IsValidPhoneNumber(string phoneNumber) =>
        Regex.IsMatch(phoneNumber, @"^0\d{9}$");

        private static string NormalizeEmail(string? email) =>
       string.IsNullOrWhiteSpace(email) ? string.Empty : email.Trim();

        private static bool IsValidEmail(string email) =>
       Regex.IsMatch(
           email,
           @"^(?!.*\.\.)(?!\.)(?!.*\.$)[A-Za-z0-9._%+\-']+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$",
           RegexOptions.IgnoreCase);

        private async Task UpdatePasswordAsync(User user, string passwordHash)
        {
            user.PasswordHash = passwordHash;
            user.UpdatedAt = DateTime.UtcNow;
            await _tokenRepo.RevokeAllForUserAsync(user.Id);
            await _userRepo.SaveChangesAsync();
        }

        private async Task RegisterFailedLoginAsync(User user, DateTime nowUtc)
        {
            user.FailedLoginCount++;
            var maxFailedAttempts = _configurationProvider.GetInt("Login.MaxFailedAttempts", 5);
            if (user.FailedLoginCount >= maxFailedAttempts)
            {
                var lockoutMinutes = _configurationProvider.GetInt("Login.LockoutMinutes", 15);
                user.LockedUntilUtc = nowUtc.AddMinutes(lockoutMinutes);
                await _tokenRepo.RevokeAllForUserAsync(user.Id);
            }

            user.UpdatedAt = nowUtc;
            await _userRepo.SaveChangesAsync();
        }

        private async Task TrySendOtpEmailAsync(string email, Guid userId, OtpPurpose purpose)
        {
            var code = await _otp.GenerateAsync(email, purpose, userId);
            var purposeKey = purpose == OtpPurpose.VerifyEmail ? "VerifyEmail" : "ForgotPassword";
            try
            {
                await _email.SendOtpEmailAsync(email, code, purposeKey);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to send {Purpose} OTP email to {Email}", purpose, email);
                throw new EmailDeliveryException(ex);
            }
        }
    }
