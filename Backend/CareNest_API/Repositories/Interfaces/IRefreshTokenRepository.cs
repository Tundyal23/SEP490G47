using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces
{
    public interface IRefreshTokenRepository
    {
        void Add(RefreshToken token);
        Task<RefreshToken?> FindByTokenAsync(string token);
        Task RevokeAllForUserAsync(Guid userId);
        Task SaveChangesAsync();
    }
}
