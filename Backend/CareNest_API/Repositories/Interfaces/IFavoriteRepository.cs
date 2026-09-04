using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;
    public interface IFavoriteRepository
    {
        Task<bool> isFavoriteCareRequest(Guid caregiverProfileId, Guid careRequestId);
        Task addFavoriteCareRequest(Guid caregiverProfileId, Guid careRequestId);
        Task<bool> toggleFavoriteCareRequest(Guid caregiverProfileId, Guid careRequestId, Guid? actorUserId = null);
        Task<HashSet<Guid>> getFavoriteCareRequestIds(Guid caregiverProfileId, IEnumerable<Guid> careRequestIds);
        Task<bool> isFavoriteCaregiver(Guid familyProfileId, Guid caregiverProfileId);
        Task<bool> toggleFavoriteCaregiver(Guid familyProfileId, Guid caregiverProfileId, Guid? actorUserId = null);
        Task<HashSet<Guid>> getFavoriteCaregiverIds(Guid familyProfileId, IEnumerable<Guid> caregiverProfileIds);
        Task<(List<CareRequest> Items, int TotalCount)> getFavoriteCareRequests(Guid caregiverProfileId, int page, int pageSize);
        Task<(List<CaregiverProfile> Items, int TotalCount)> getFavoriteCaregivers(Guid familyProfileId, int page, int pageSize);
}

