using CareNest_API.DTOs.CareRequest;

namespace CareNest_API.Services.Interfaces;

public interface ICaregiverCareRequestDiscoveryService
{
    Task<CaregiverCareRequestDiscoveryListResponse> GetListAsync(
        Guid userId,
        CaregiverCareRequestDiscoveryQuery query);
    Task<CaregiverCareRequestDiscoveryListResponse> GetPublicListAsync(
        CaregiverCareRequestDiscoveryQuery query);
    Task<CaregiverCareRequestDiscoveryDetailResponse> GetDetailAsync(Guid userId, Guid careRequestId);
    Task<CaregiverCareRequestFilterOptionsResponse> GetFilterOptionsAsync();
}
