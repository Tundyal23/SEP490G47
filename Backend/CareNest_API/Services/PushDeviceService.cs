using CareNest_API.Data;
using CareNest_API.DTOs.PushNotifications;
using CareNest_API.Models;
using CareNest_API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;
using System.Security.Cryptography;
using System.Text;

namespace CareNest_API.Services;

public sealed class PushDeviceService : IPushDeviceService
{
    private static readonly HashSet<string> SupportedPlatforms = new(StringComparer.OrdinalIgnoreCase)
    {
        "android",
        "ios",
        "web"
    };

    private readonly CareNestDbContext _dbContext;

    public PushDeviceService(CareNestDbContext dbContext)
    {
        _dbContext = dbContext;
    }

    public async Task RegisterAsync(Guid userId, RegisterPushDeviceRequest request, CancellationToken cancellationToken = default)
    {
        var token = request.Token.Trim();
        var tokenHash = CreateTokenHash(token);
        var platform = request.Platform.Trim().ToLowerInvariant();
        if (!SupportedPlatforms.Contains(platform))
            throw new InvalidOperationException("Nền tảng nhận thông báo không được hỗ trợ.");

        var now = DateTime.UtcNow;
        var device = await _dbContext.UserPushDevices
            .IgnoreQueryFilters()
            .SingleOrDefaultAsync(item => item.TokenHash == tokenHash, cancellationToken);

        if (device is null)
        {
            _dbContext.UserPushDevices.Add(new UserPushDevice
            {
                Id = Guid.NewGuid(),
                UserId = userId,
                Token = token,
                TokenHash = tokenHash,
                Platform = platform,
                IsActive = true,
                CreatedAt = now,
                LastSeenAt = now,
                IsDeleted = false
            });
        }
        else
        {
            device.UserId = userId;
            device.Platform = platform;
            device.IsActive = true;
            device.IsDeleted = false;
            device.LastSeenAt = now;
            device.DeactivatedAt = null;
        }

        await _dbContext.SaveChangesAsync(cancellationToken);
    }

    public async Task UnregisterAsync(Guid userId, UnregisterPushDeviceRequest request, CancellationToken cancellationToken = default)
    {
        var token = request.Token.Trim();
        var tokenHash = CreateTokenHash(token);
        var device = await _dbContext.UserPushDevices.SingleOrDefaultAsync(
            item => item.UserId == userId && item.TokenHash == tokenHash && !item.IsDeleted,
            cancellationToken);

        if (device is null)
            return;

        device.IsActive = false;
        device.DeactivatedAt = DateTime.UtcNow;
        await _dbContext.SaveChangesAsync(cancellationToken);
    }

    // SQL Server indexes the fixed-size hash, while the original FCM token remains intact.
    private static string CreateTokenHash(string token) =>
        Convert.ToHexString(SHA256.HashData(Encoding.Unicode.GetBytes(token)));
}
