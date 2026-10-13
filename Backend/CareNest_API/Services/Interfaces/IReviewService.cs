using CareNest_API.DTOs.Review;

namespace CareNest_API.Services.Interfaces;

public interface IReviewService
{
    Task<FamilyCaregiverReviewResponse> CreateAsync(Guid familyUserId, CreateCaregiverReviewRequest request);
    Task<FamilyCaregiverReviewResponse> GetForFamilyAsync(Guid familyUserId, Guid reviewId);
    Task<FamilyCaregiverReviewListResponse> GetForFamilyAsync(Guid familyUserId, ReviewListQuery query);
    Task<EligibleCaregiverReviewBookingListResponse> GetEligibleBookingsAsync(Guid familyUserId, ReviewListQuery query);
    Task<FamilyCaregiverReviewResponse> UpdateAsync(Guid familyUserId, Guid reviewId, UpdateCaregiverReviewRequest request);
    Task DeleteAsync(Guid familyUserId, Guid reviewId);
    Task<CaregiverReviewListResponse> GetForCaregiverAsync(Guid caregiverProfileId, ReviewListQuery query);
    Task<CaregiverMyFeedbackResponse> GetMyFeedbackAsync(Guid caregiverUserId, CaregiverMyFeedbackQuery query);
}
