using CareNest_API.DTOs.CareRequest;

namespace CareNest_API.Services.Interfaces;

public interface ICareRequestService
{
    Task<IReadOnlyList<CareRequestResponse>> GetMyCareRequestsAsync(Guid userId);
    Task<CareRequestPrefillResponse> GetPrefillAsync(Guid userId);
    Task<CareRequestResponse> GetDetailAsync(Guid userId, Guid careRequestId);
    Task<Guid> CreateAsync(Guid userId, CreateCareRequestRequest request, CancellationToken cancellationToken = default);
    Task UpdateAsync(Guid userId, Guid careRequestId, UpdateCareRequestRequest request, CancellationToken cancellationToken = default);
    Task DeleteAsync(Guid userId, Guid careRequestId);
    Task<bool> ToggleVisibilityAsync(Guid userId, Guid careRequestId);
}
