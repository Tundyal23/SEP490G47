using CareNest_API.Data;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

    public class OtpRepository : IOtpRepository
    {
    private readonly CareNestDbContext _db;

    public OtpRepository(CareNestDbContext db) => _db = db;

    public void Add(OtpCode otp) => _db.OtpCodes.Add(otp);

    public async Task<OtpCode?> FindActiveAsync(string email, OtpPurpose purpose, int maxAttempts)
    {
        IQueryable<OtpCode> query = _db.OtpCodes;
        if (purpose == OtpPurpose.ForgotPassword)
        {
            if (_db.Database.CurrentTransaction == null)
                throw new InvalidOperationException("Password reset OTP validation requires a transaction.");
            // Keep the selected OTP locked until password update and session revocation commit.
            query = _db.OtpCodes.FromSqlInterpolated(
                $"SELECT * FROM [dbo].[OtpCodes] WITH (UPDLOCK, HOLDLOCK) WHERE Email = {email} AND Purpose = {(int)purpose}");
        }
        return await query.FirstOrDefaultAsync(o =>
           o.Email == email &&
           o.Purpose == (int)purpose &&
           !o.IsUsed &&
           o.ExpiresAt > DateTime.UtcNow &&
           o.AttemptCount < maxAttempts &&
           !o.IsDeleted);
    }

    public async Task MarkPreviousAsUsedAsync(string email, OtpPurpose purpose)
    {
        var previous = await _db.OtpCodes
            .Where(o => o.Email == email && o.Purpose == (int)purpose && !o.IsUsed && !o.IsDeleted)
            .ToListAsync();

        foreach (var otp in previous)
        {
            otp.IsUsed = true;
            otp.UsedAt = DateTime.UtcNow;
        }
    }

    public async Task CleanupExpiredAsync()
    {
        var expired = await _db.OtpCodes
            .Where(o => o.ExpiresAt < DateTime.UtcNow && !o.IsDeleted)
            .ToListAsync();

        _db.OtpCodes.RemoveRange(expired);
    }

    public async Task SaveChangesAsync() => await _db.SaveChangesAsync();
}

