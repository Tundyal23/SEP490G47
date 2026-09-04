using CareNest_API.DTOs.Caregiver;

namespace CareNest_API.Services.Interfaces;
    public interface ICaregiverService
    {
        Task<CaregiverPagedResultResponse> GetListAsync(CaregiverListRequest request, Guid? currentFamilyProfileId = null);
        Task<CaregiverDetailResponse> GetDetailAsync(Guid caregiverProfileId, Guid? currentFamilyProfileId = null);
        Task<CaregiverPagedResultResponse> GetFavoritesAsync(Guid familyProfileId, int page = 1, int pageSize = 12);
        Task<(bool IsFavorite, Guid CaregiverUserId)> ToggleFavoriteAsync(Guid familyProfileId, Guid caregiverProfileId, Guid actorUserId);

}

