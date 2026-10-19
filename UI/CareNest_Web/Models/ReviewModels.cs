namespace CareNest_Web.Models;

public sealed class ReviewItem
{
    public Guid Id { get; set; }
    public Guid BookingRecordId { get; set; }
    public int Rating { get; set; }
    public string? Comment { get; set; }
    public DateTime CreatedAt { get; set; }
    public string ReviewerName { get; set; } = "";
    public string CaregiverName { get; set; } = "";
    public string CareRequestTitle { get; set; } = "";
}

public sealed class ReviewList
{
    public List<ReviewItem> Items { get; set; } = [];
    public int Total { get; set; }
    public decimal? AverageRating { get; set; }
    public int TotalReviews { get; set; }
}

public sealed class ReviewEligibleBooking
{
    public Guid BookingRecordId { get; set; }
    public string CaregiverName { get; set; } = "";
    public DateOnly StartDate { get; set; }
    public DateOnly EndDate { get; set; }
    public bool HasReview { get; set; }
}

public sealed class ReviewEligibleList
{
    public List<ReviewEligibleBooking> Items { get; set; } = [];
}

public sealed class ReviewPage
{
    public bool IsFamily { get; set; }
    public List<ReviewItem> Items { get; set; } = [];
    public List<ReviewEligibleBooking> EligibleBookings { get; set; } = [];
    public decimal? AverageRating { get; set; }
    public string? Error { get; set; }
}
