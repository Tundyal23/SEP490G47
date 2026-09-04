using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories
{
    public class RefreshTokenRepository : IRefreshTokenRepository
    {
        private readonly CareNestDbContext _db;

        public RefreshTokenRepository(CareNestDbContext db) => _db = db;

        public void Add(RefreshToken token) => _db.RefreshTokens.Add(token);

        public async Task<RefreshToken?> FindByTokenAsync(string token) =>
       await _db.RefreshTokens.FirstOrDefaultAsync(rt =>
           rt.Token == token && !rt.IsDeleted);

        public async Task RevokeAllForUserAsync(Guid userId)
        {
            var tokens = await _db.RefreshTokens
                .Where(rt => rt.UserId == userId && !rt.IsRevoked && !rt.IsDeleted)
                .ToListAsync();

            foreach (var token in tokens)
            {
                token.IsRevoked = true;
                token.RevokedAt = DateTime.UtcNow;
            }
        }

        public async Task SaveChangesAsync() => await _db.SaveChangesAsync();
    }
}
