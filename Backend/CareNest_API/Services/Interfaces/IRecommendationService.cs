using CareNest_API.DTOs.Recommendation;

namespace CareNest_API.Services.Interfaces;

public interface IRecommendationService
{
    Task<CaregiverRecommendationListResponse> GetCaregiverRecommendationsAsync(
        Guid familyUserId,
        Guid careRequestId,
        int topK,
        CancellationToken cancellationToken = default);

    Task<CareRequestRecommendationListResponse> GetCareRequestRecommendationsAsync(
        Guid caregiverUserId,
        int topK,
        CancellationToken cancellationToken = default);
}
