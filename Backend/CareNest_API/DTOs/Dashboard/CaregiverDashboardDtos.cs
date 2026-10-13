namespace CareNest_API.DTOs.Dashboard;

public sealed class CaregiverDashboardResponse
{
    public CaregiverDashboardProfileResponse Profile { get; init; } = new();
    public CaregiverDashboardApplicationOverviewResponse Applications { get; init; } = new();
    public CaregiverDashboardBookingOverviewResponse Bookings { get; init; } = new();
    public CaregiverDashboardCareTaskOverviewResponse CareTasks { get; init; } = new();
    public CaregiverDashboardRatingResponse Rating { get; init; } = new();
    public CaregiverDashboardSubscriptionResponse Subscription { get; init; } = new();
    public CaregiverDashboardActionSummaryResponse Actions { get; init; } = new();
}

public sealed class CaregiverDashboardProfileResponse
{
    public int ProfileCompleteness { get; init; }
    public int VerificationStatus { get; init; }
    public DateTime? VerifiedAt { get; init; }
    public bool NeedsProfileCompletion { get; init; }
    public bool NeedsVerification { get; init; }
}

public sealed class CaregiverDashboardApplicationOverviewResponse
{
    public int Total { get; init; }
    public int Pending { get; init; }
    public int Approved { get; init; }
    public int Rejected { get; init; }
    public int Withdrawn { get; init; }
}

public sealed class CaregiverDashboardBookingOverviewResponse
{
    public int PendingConfirmation { get; init; }
    public int Upcoming { get; init; }
    public int Active { get; init; }
    public int PendingAgreementSignatures { get; init; }
    public CaregiverDashboardBookingActionResponse? NextBookingAction { get; init; }
    public CaregiverDashboardAgreementActionResponse? NextAgreementSignature { get; init; }
}

public sealed class CaregiverDashboardBookingActionResponse
{
    public Guid BookingId { get; init; }
    public Guid CareRequestId { get; init; }
    public string CareRequestTitle { get; init; } = string.Empty;
    public string FamilyName { get; init; } = string.Empty;
    public DateOnly StartDate { get; init; }
    public DateOnly? EndDate { get; init; }
    public DateTime CreatedAt { get; init; }
}

public sealed class CaregiverDashboardAgreementActionResponse
{
    public Guid ContractId { get; init; }
    public Guid BookingId { get; init; }
    public Guid CareRequestId { get; init; }
    public string CareRequestTitle { get; init; } = string.Empty;
    public string FamilyName { get; init; } = string.Empty;
    public DateOnly StartDate { get; init; }
    public DateOnly? EndDate { get; init; }
    public DateTime CreatedAt { get; init; }
}

public sealed class CaregiverDashboardCareTaskOverviewResponse
{
    public int Pending { get; init; }
    public int Completed { get; init; }
    public int Overdue { get; init; }
    public int Missed { get; init; }
    public CaregiverDashboardNextCareTaskResponse? NextCareTask { get; init; }
}

public sealed class CaregiverDashboardNextCareTaskResponse
{
    public Guid OccurrenceId { get; init; }
    public Guid ContractId { get; init; }
    public string Title { get; init; } = string.Empty;
    public DateTime ScheduledStartAtUtc { get; init; }
    public DateTime? ScheduledEndAtUtc { get; init; }
    public byte Status { get; init; }
}

public sealed class CaregiverDashboardRatingResponse
{
    public decimal? AverageRating { get; init; }
    public int TotalReviews { get; init; }
    public int RecentReviewsLast30Days { get; init; }
}

public sealed class CaregiverDashboardSubscriptionResponse
{
    public bool HasActiveSubscription { get; init; }
    public Guid? UserSubscriptionId { get; init; }
    public string? PlanName { get; init; }
    public int? Status { get; init; }
    public DateTime? EndDate { get; init; }
    public bool NeedsRenewal { get; init; }
}

public sealed class CaregiverDashboardActionSummaryResponse
{
    public int PendingBookingResponses { get; init; }
    public int PendingAgreementSignatures { get; init; }
    public int PendingCareTasksToday { get; init; }
    public int OverdueCareTasksToday { get; init; }
}
