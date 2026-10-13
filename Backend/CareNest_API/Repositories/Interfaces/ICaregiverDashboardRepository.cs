using CareNest_API.DTOs.Dashboard;
using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface ICaregiverDashboardRepository
{
    Task<CaregiverProfile?> GetProfileAsync(Guid caregiverUserId);
    Task<CaregiverDashboardApplicationOverviewResponse> GetApplicationOverviewAsync(Guid caregiverProfileId);
    Task<CaregiverDashboardBookingOverviewResponse> GetBookingOverviewAsync(Guid caregiverProfileId, DateOnly currentDate);
    Task<CaregiverDashboardBookingActionResponse?> GetNextBookingActionAsync(Guid caregiverProfileId);
    Task<CaregiverDashboardAgreementActionResponse?> GetNextAgreementSignatureAsync(Guid caregiverProfileId);
    Task<CaregiverDashboardCareTaskOverviewResponse> GetCareTaskOverviewAsync(
        Guid caregiverUserId,
        DateTime dayStartUtc,
        DateTime dayEndUtc);
    Task<CaregiverDashboardNextCareTaskResponse?> GetNextCareTaskAsync(Guid caregiverUserId, DateTime nowUtc);
    Task<(decimal? AverageRating, int TotalReviews, int RecentReviews)> GetRatingOverviewAsync(
        Guid caregiverUserId,
        DateTime recentSinceUtc);
    Task<UserSubscription?> GetActiveSubscriptionAsync(Guid caregiverUserId, DateTime nowUtc);
}
