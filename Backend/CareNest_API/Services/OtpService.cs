using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using System.Security.Cryptography;

namespace CareNest_API.Services;
    public class OtpService : IOtpService
    {
        private readonly IOtpRepository _otpRepo;
        private readonly ISystemConfigurationProvider _configurationProvider;

        public OtpService(IOtpRepository otpRepo, ISystemConfigurationProvider configurationProvider)
        {
            _otpRepo = otpRepo;
            _configurationProvider = configurationProvider;
        }

        public virtual async Task<string> GenerateAsync(string email, OtpPurpose purpose, Guid? userId = null)
        {
            await _otpRepo.MarkPreviousAsUsedAsync(email, purpose);

            var code = RandomNumberGenerator.GetInt32(100000, 999999).ToString();
            var otp = new OtpCode
            {
                Id = Guid.NewGuid(),
                UserId = userId,
                Email = email,
                Code = code,
                Purpose = (int)purpose,
                ExpiresAt = DateTime.UtcNow.AddMinutes(_configurationProvider.GetInt("Auth.OtpExpirationMinutes", 10)),
                CreatedAt = DateTime.UtcNow
            };

            _otpRepo.Add(otp);
            await _otpRepo.SaveChangesAsync();
            return code;
        }

        public virtual async Task<OtpCode?> ValidateAsync(string email, string code, OtpPurpose purpose)
        {
            var otp = await _otpRepo.FindActiveAsync(
                email,
                purpose,
                _configurationProvider.GetInt("Auth.MaxOtpAttempts", 5));
            if (otp == null) return null;

            otp.AttemptCount++;

            if (otp.Code != code)
            {
                await _otpRepo.SaveChangesAsync();
                return null;
            }

            otp.IsUsed = true;
            otp.UsedAt = DateTime.UtcNow;
            await _otpRepo.SaveChangesAsync();

            return otp;
        }
}

