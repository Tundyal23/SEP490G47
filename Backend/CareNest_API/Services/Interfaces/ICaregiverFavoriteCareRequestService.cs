using CareNest_API.DTOs.CareRequest;

namespace CareNest_API.Services.Interfaces;

public interface ICaregiverFavoriteCareRequestService
{
    Task<FavoriteCareRequestToggleResponse> ToggleAsync(Guid userId, Guid careRequestId);
    Task<CaregiverCareRequestDiscoveryListResponse> GetFavoritesAsync(Guid userId, int page, int pageSize);
}
