using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IReviewRepository
{
    Task<FamilyProfile?> GetFamilyProfileAsync(Guid familyUserId);
    Task<BookingRecord?> GetBookingForFamilyAsync(Guid bookingRecordId, Guid familyUserId);
    Task<(List<BookingRecord> Items, int Total)> GetEligibleBookingsForFamilyAsync(
        Guid familyUserId, DateOnly completedBefore, int skip, int take);
    Task<Review?> GetReviewForFamilyAsync(Guid reviewId, Guid familyUserId);
    Task<(List<Review> Items, int Total)> GetReviewsForFamilyAsync(Guid familyUserId, int skip, int take);
    Task<CaregiverProfile?> GetCaregiverProfileAsync(Guid caregiverProfileId);
    Task<CaregiverProfile?> GetCaregiverProfileByUserIdAsync(Guid caregiverUserId);
    Task<(List<Review> Items, int Total)> GetVisibleReviewsForCaregiverAsync(
        Guid caregiverProfileId, int skip, int take);
    Task<(decimal? AverageRating, int TotalReviews)> GetVisibleReviewSummaryAsync(Guid caregiverUserId);
    Task<(List<Review> Items, int Total)> GetMyVisibleReviewsForCaregiverAsync(
        Guid caregiverProfileId, int? rating, DateOnly? fromDate, DateOnly? toDate, int skip, int take);
    Task<(decimal? AverageRating, int TotalReviews, List<(int Rating, int Count)> Distribution)>
        GetMyVisibleReviewSummaryForCaregiverAsync(Guid caregiverUserId);
    void Add(Review review);
    Task SaveChangesAsync();
}
