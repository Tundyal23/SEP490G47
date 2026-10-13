using CareNest_API.DTOs.Review;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class ReviewService(
    IReviewRepository repository,
    IAvatarUrlResolver avatarUrlResolver) : IReviewService
{
    public async Task<FamilyCaregiverReviewResponse> CreateAsync(Guid familyUserId, CreateCaregiverReviewRequest request)
    {
        ValidateRequest(request.Rating, request.Comment);
        await RequireFamilyAsync(familyUserId);

        var booking = await repository.GetBookingForFamilyAsync(request.BookingRecordId, familyUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy booking thuộc Family hiện tại.");
        EnsureBookingCanBeReviewed(booking);

        if (booking.Reviews.Any(review => review.ReviewerUserId == familyUserId && !review.IsDeleted))
            throw new InvalidOperationException("Bạn đã đánh giá Caregiver cho booking này.");

        var now = DateTime.UtcNow;
        var review = new Review
        {
            Id = Guid.NewGuid(),
            ReviewerUserId = familyUserId,
            RevieweeUserId = booking.CaregiverProfile.UserId,
            BookingRecordId = booking.Id,
            Rating = request.Rating,
            Comment = NormalizeComment(request.Comment),
            IsVisible = true,
            CreatedAt = now,
            CreatedBy = familyUserId,
            IsDeleted = false
        };

        repository.Add(review);
        await repository.SaveChangesAsync();
        await RefreshCaregiverRatingAsync(booking.CaregiverProfile, familyUserId, now);
        await repository.SaveChangesAsync();

        review.BookingRecord = booking;
        review.ReviewerUser = booking.FamilyProfile.User;
        review.RevieweeUser = booking.CaregiverProfile.User;
        return MapFamilyReview(review);
    }

    public async Task<FamilyCaregiverReviewResponse> GetForFamilyAsync(Guid familyUserId, Guid reviewId)
    {
        var review = await repository.GetReviewForFamilyAsync(reviewId, familyUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy đánh giá.");
        return MapFamilyReview(review);
    }

    public async Task<FamilyCaregiverReviewListResponse> GetForFamilyAsync(Guid familyUserId, ReviewListQuery query)
    {
        await RequireFamilyAsync(familyUserId);
        var (page, pageSize) = NormalizePage(query);
        var (items, total) = await repository.GetReviewsForFamilyAsync(familyUserId, (page - 1) * pageSize, pageSize);
        return new FamilyCaregiverReviewListResponse
        {
            Items = items.Select(MapFamilyReview).ToList(),
            Total = total,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<EligibleCaregiverReviewBookingListResponse> GetEligibleBookingsAsync(Guid familyUserId, ReviewListQuery query)
    {
        await RequireFamilyAsync(familyUserId);
        var (page, pageSize) = NormalizePage(query);
        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var (items, total) = await repository.GetEligibleBookingsForFamilyAsync(
            familyUserId, today, (page - 1) * pageSize, pageSize);

        return new EligibleCaregiverReviewBookingListResponse
        {
            Items = items.Select(booking =>
            {
                var review = booking.Reviews.FirstOrDefault(item => !item.IsDeleted && item.ReviewerUserId == familyUserId);
                return new EligibleCaregiverReviewBookingResponse
                {
                    BookingRecordId = booking.Id,
                    CaregiverProfileId = booking.CaregiverProfileId,
                    CaregiverUserId = booking.CaregiverProfile.UserId,
                    CaregiverName = GetFullName(booking.CaregiverProfile.User),
                    StartDate = booking.StartDate,
                    EndDate = booking.EndDate!.Value,
                    HasReview = review != null,
                    ReviewId = review?.Id
                };
            }).ToList(),
            Total = total,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<FamilyCaregiverReviewResponse> UpdateAsync(
        Guid familyUserId, Guid reviewId, UpdateCaregiverReviewRequest request)
    {
        ValidateRequest(request.Rating, request.Comment);
        var review = await repository.GetReviewForFamilyAsync(reviewId, familyUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy đánh giá.");

        var now = DateTime.UtcNow;
        review.Rating = request.Rating;
        review.Comment = NormalizeComment(request.Comment);
        review.UpdatedAt = now;
        review.UpdatedBy = familyUserId;

        await repository.SaveChangesAsync();
        await RefreshCaregiverRatingAsync(review.BookingRecord.CaregiverProfile, familyUserId, now);
        await repository.SaveChangesAsync();
        return MapFamilyReview(review);
    }

    public async Task DeleteAsync(Guid familyUserId, Guid reviewId)
    {
        var review = await repository.GetReviewForFamilyAsync(reviewId, familyUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy đánh giá.");

        var now = DateTime.UtcNow;
        review.IsDeleted = true;
        review.UpdatedAt = now;
        review.UpdatedBy = familyUserId;

        await repository.SaveChangesAsync();
        await RefreshCaregiverRatingAsync(review.BookingRecord.CaregiverProfile, familyUserId, now);
        await repository.SaveChangesAsync();
    }

    public async Task<CaregiverReviewListResponse> GetForCaregiverAsync(Guid caregiverProfileId, ReviewListQuery query)
    {
        var caregiver = await repository.GetCaregiverProfileAsync(caregiverProfileId)
            ?? throw new KeyNotFoundException("Không tìm thấy Caregiver.");
        var (page, pageSize) = NormalizePage(query);
        var (items, total) = await repository.GetVisibleReviewsForCaregiverAsync(caregiverProfileId, (page - 1) * pageSize, pageSize);

        return new CaregiverReviewListResponse
        {
            Items = items.Select(MapPublicReview).ToList(),
            Total = total,
            Page = page,
            PageSize = pageSize,
            AverageRating = caregiver.AverageRating,
            TotalReviews = caregiver.TotalReviews
        };
    }

    public async Task<CaregiverMyFeedbackResponse> GetMyFeedbackAsync(
        Guid caregiverUserId,
        CaregiverMyFeedbackQuery query)
    {
        if (query.FromDate.HasValue && query.ToDate.HasValue && query.FromDate.Value > query.ToDate.Value)
            throw new ArgumentException("Ngày bắt đầu lọc không được sau ngày kết thúc lọc.");

        var caregiver = await repository.GetCaregiverProfileByUserIdAsync(caregiverUserId)
            ?? throw new InvalidOperationException("Tài khoản chưa hoàn tất hồ sơ Caregiver.");
        var page = Math.Max(1, query.Page);
        var pageSize = Math.Clamp(query.PageSize, 1, 100);
        var (items, total) = await repository.GetMyVisibleReviewsForCaregiverAsync(
            caregiver.Id,
            query.Rating,
            query.FromDate,
            query.ToDate,
            (page - 1) * pageSize,
            pageSize);
        var (averageRating, totalReviews, distribution) = await repository
            .GetMyVisibleReviewSummaryForCaregiverAsync(caregiverUserId);
        var distributionByRating = distribution.ToDictionary(item => item.Rating, item => item.Count);

        return new CaregiverMyFeedbackResponse
        {
            Summary = new CaregiverMyFeedbackSummaryResponse
            {
                AverageRating = averageRating.HasValue ? decimal.Round(averageRating.Value, 2) : null,
                TotalReviews = totalReviews,
                RatingDistribution = Enumerable.Range(1, 5)
                    .Select(rating => new CaregiverRatingDistributionItemResponse
                    {
                        Rating = rating,
                        Count = distributionByRating.GetValueOrDefault(rating)
                    })
                    .ToList()
            },
            Items = items.Select(review => new CaregiverMyFeedbackItemResponse
            {
                Id = review.Id,
                BookingRecordId = review.BookingRecordId,
                CareRequestTitle = review.BookingRecord.CareApplication.CareRequest.Title,
                Rating = review.Rating,
                Comment = review.Comment,
                CreatedAt = review.CreatedAt,
                UpdatedAt = review.UpdatedAt,
                ReviewerName = GetFullName(review.ReviewerUser),
                ReviewerAvatarUrl = avatarUrlResolver.Resolve(review.ReviewerUser.AvatarUrl)
            }).ToList(),
            Total = total,
            Page = page,
            PageSize = pageSize
        };
    }

    private async Task<FamilyProfile> RequireFamilyAsync(Guid familyUserId) =>
        await repository.GetFamilyProfileAsync(familyUserId)
        ?? throw new InvalidOperationException("Tài khoản chưa hoàn tất hồ sơ Family.");

    private static void EnsureBookingCanBeReviewed(BookingRecord booking)
    {
        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        if (!booking.EndDate.HasValue || booking.EndDate.Value >= today)
            throw new InvalidOperationException("Chỉ có thể đánh giá sau khi dịch vụ chăm sóc đã kết thúc.");
        if (!booking.FamilyConfirmedAt.HasValue || !booking.CaregiverConfirmedAt.HasValue)
            throw new InvalidOperationException("Booking chưa được cả Family và Caregiver xác nhận.");
        if (!booking.Contracts.Any(contract => !contract.IsDeleted && contract.SignedByFamily && contract.SignedByCaregiver))
            throw new InvalidOperationException("Booking chưa có Care Agreement được hai bên ký.");
    }

    private async Task RefreshCaregiverRatingAsync(CaregiverProfile caregiver, Guid actorUserId, DateTime updatedAt)
    {
        var (averageRating, totalReviews) = await repository.GetVisibleReviewSummaryAsync(caregiver.UserId);
        caregiver.AverageRating = averageRating.HasValue ? decimal.Round(averageRating.Value, 2) : null;
        caregiver.TotalReviews = totalReviews;
        caregiver.UpdatedAt = updatedAt;
        caregiver.UpdatedBy = actorUserId;
    }

    private static void ValidateRequest(int rating, string? comment)
    {
        if (rating is < 1 or > 5)
            throw new ArgumentException("Rating phải nằm trong khoảng từ 1 đến 5.");
        if (comment?.Trim().Length > 2000)
            throw new ArgumentException("Nhận xét không được vượt quá 2000 ký tự.");
    }

    private static (int Page, int PageSize) NormalizePage(ReviewListQuery query) =>
        (Math.Max(1, query.Page), Math.Clamp(query.PageSize, 1, 100));

    private static string? NormalizeComment(string? comment) =>
        string.IsNullOrWhiteSpace(comment) ? null : comment.Trim();

    private static FamilyCaregiverReviewResponse MapFamilyReview(Review review) => new()
    {
        Id = review.Id,
        BookingRecordId = review.BookingRecordId,
        Rating = review.Rating,
        Comment = review.Comment,
        CreatedAt = review.CreatedAt,
        UpdatedAt = review.UpdatedAt,
        ReviewerName = GetFullName(review.ReviewerUser),
        CaregiverProfileId = review.BookingRecord.CaregiverProfileId,
        CaregiverUserId = review.RevieweeUserId,
        CaregiverName = GetFullName(review.BookingRecord.CaregiverProfile.User)
    };

    private static CaregiverReviewResponse MapPublicReview(Review review) => new()
    {
        Id = review.Id,
        BookingRecordId = review.BookingRecordId,
        Rating = review.Rating,
        Comment = review.Comment,
        CreatedAt = review.CreatedAt,
        UpdatedAt = review.UpdatedAt,
        ReviewerName = GetFullName(review.ReviewerUser)
    };

    private static string GetFullName(User user) => $"{user.FirstName} {user.LastName}".Trim();
}
