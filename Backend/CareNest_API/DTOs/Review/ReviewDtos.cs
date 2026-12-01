using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.Review;

public sealed class CreateCaregiverReviewRequest
{
    [Required]
    public Guid BookingRecordId { get; set; }

    [Range(1, 5)]
    public int Rating { get; set; }

    [StringLength(2000)]
    public string? Comment { get; set; }
}

public sealed class UpdateCaregiverReviewRequest
{
    [Range(1, 5)]
    public int Rating { get; set; }

    [StringLength(2000)]
    public string? Comment { get; set; }
}

public sealed class ReviewListQuery
{
    [Range(1, int.MaxValue)]
    public int Page { get; set; } = 1;

    [Range(1, 100)]
    public int PageSize { get; set; } = 20;
}

public sealed class CaregiverMyFeedbackQuery
{
    [Range(1, 5)]
    public int? Rating { get; set; }
    public DateOnly? FromDate { get; set; }
    public DateOnly? ToDate { get; set; }
    [Range(1, int.MaxValue)] public int Page { get; set; } = 1;
    [Range(1, 100)] public int PageSize { get; set; } = 20;
}

public sealed class CaregiverRatingDistributionItemResponse
{
    public int Rating { get; init; }
    public int Count { get; init; }
}

public sealed class CaregiverMyFeedbackSummaryResponse
{
    public decimal? AverageRating { get; init; }
    public int TotalReviews { get; init; }
    public IReadOnlyList<CaregiverRatingDistributionItemResponse> RatingDistribution { get; init; } = [];
}

public sealed class CaregiverMyFeedbackItemResponse
{
    public Guid Id { get; init; }
    public Guid BookingRecordId { get; init; }
    public string CareRequestTitle { get; init; } = string.Empty;
    public int Rating { get; init; }
    public string? Comment { get; init; }
    public DateTime CreatedAt { get; init; }
    public DateTime? UpdatedAt { get; init; }
    public string ReviewerName { get; init; } = string.Empty;
    public string? ReviewerAvatarUrl { get; init; }
}

public sealed class CaregiverMyFeedbackResponse
{
    public CaregiverMyFeedbackSummaryResponse Summary { get; init; } = new();
    public IReadOnlyList<CaregiverMyFeedbackItemResponse> Items { get; init; } = [];
    public int Total { get; init; }
    public int Page { get; init; }
    public int PageSize { get; init; }
}

public class CaregiverReviewResponse
{
    public Guid Id { get; init; }
    public Guid BookingRecordId { get; init; }
    public int Rating { get; init; }
    public string? Comment { get; init; }
    public DateTime CreatedAt { get; init; }
    public DateTime? UpdatedAt { get; init; }
    public string ReviewerName { get; init; } = string.Empty;
}

public sealed class FamilyCaregiverReviewResponse : CaregiverReviewResponse
{
    public Guid CaregiverProfileId { get; init; }
    public Guid CaregiverUserId { get; init; }
    public string CaregiverName { get; init; } = string.Empty;
}

public sealed class CaregiverReviewListResponse
{
    public IReadOnlyList<CaregiverReviewResponse> Items { get; init; } = [];
    public int Total { get; init; }
    public int Page { get; init; }
    public int PageSize { get; init; }
    public decimal? AverageRating { get; init; }
    public int TotalReviews { get; init; }
}

public sealed class FamilyCaregiverReviewListResponse
{
    public IReadOnlyList<FamilyCaregiverReviewResponse> Items { get; init; } = [];
    public int Total { get; init; }
    public int Page { get; init; }
    public int PageSize { get; init; }
}

public sealed class EligibleCaregiverReviewBookingResponse
{
    public Guid BookingRecordId { get; init; }
    public Guid CaregiverProfileId { get; init; }
    public Guid CaregiverUserId { get; init; }
    public string CaregiverName { get; init; } = string.Empty;
    public DateOnly StartDate { get; init; }
    public DateOnly? EndDate { get; init; }
    public bool HasReview { get; init; }
    public Guid? ReviewId { get; init; }
}

public sealed class EligibleCaregiverReviewBookingListResponse
{
    public IReadOnlyList<EligibleCaregiverReviewBookingResponse> Items { get; init; } = [];
    public int Total { get; init; }
    public int Page { get; init; }
    public int PageSize { get; init; }
}
