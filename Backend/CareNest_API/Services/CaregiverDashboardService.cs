using CareNest_API.DTOs.Dashboard;
using CareNest_API.Enums;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CaregiverDashboardService(
    ICaregiverDashboardRepository repository) : ICaregiverDashboardService
{
    private const int SubscriptionRenewalWindowDays = 7;
    private const string CareTaskTimeZoneId = "SE Asia Standard Time";

    public async Task<CaregiverDashboardResponse> GetAsync(Guid caregiverUserId)
    {
        var profile = await repository.GetProfileAsync(caregiverUserId)
            ?? throw new InvalidOperationException("Tài khoản chưa hoàn tất hồ sơ Caregiver.");

        var nowUtc = DateTime.UtcNow;
        var (today, dayStartUtc, dayEndUtc) = GetCareTaskDayRange(nowUtc);
        var applications = await repository.GetApplicationOverviewAsync(profile.Id);
        var bookings = await repository.GetBookingOverviewAsync(profile.Id, today);
        var careTasks = await repository.GetCareTaskOverviewAsync(caregiverUserId, dayStartUtc, dayEndUtc);

        return new CaregiverDashboardResponse
        {
            Profile = new CaregiverDashboardProfileResponse
            {
                ProfileCompleteness = profile.ProfileCompleteness,
                VerificationStatus = profile.VerificationStatus,
                VerifiedAt = profile.VerifiedAt,
                NeedsProfileCompletion = profile.ProfileCompleteness < 100,
                NeedsVerification = profile.VerificationStatus != (int)VerificationStatus.Approved
            },
            Applications = applications,
            Bookings = new CaregiverDashboardBookingOverviewResponse
            {
                PendingConfirmation = bookings.PendingConfirmation,
                Upcoming = bookings.Upcoming,
                Active = bookings.Active,
                PendingAgreementSignatures = bookings.PendingAgreementSignatures,
                NextBookingAction = await repository.GetNextBookingActionAsync(profile.Id),
                NextAgreementSignature = await repository.GetNextAgreementSignatureAsync(profile.Id)
            },
            CareTasks = new CaregiverDashboardCareTaskOverviewResponse
            {
                Pending = careTasks.Pending,
                Completed = careTasks.Completed,
                Overdue = careTasks.Overdue,
                Missed = careTasks.Missed,
                NextCareTask = await repository.GetNextCareTaskAsync(caregiverUserId, nowUtc)
            },
            Rating = await GetRatingAsync(caregiverUserId, nowUtc),
            Subscription = await GetSubscriptionAsync(caregiverUserId, nowUtc),
            Actions = new CaregiverDashboardActionSummaryResponse
            {
                PendingBookingResponses = bookings.PendingConfirmation,
                PendingAgreementSignatures = bookings.PendingAgreementSignatures,
                PendingCareTasksToday = careTasks.Pending,
                OverdueCareTasksToday = careTasks.Overdue
            }
        };
    }

    private async Task<CaregiverDashboardRatingResponse> GetRatingAsync(Guid caregiverUserId, DateTime nowUtc)
    {
        var (averageRating, totalReviews, recentReviews) = await repository.GetRatingOverviewAsync(
            caregiverUserId,
            nowUtc.AddDays(-30));
        return new CaregiverDashboardRatingResponse
        {
            AverageRating = averageRating.HasValue ? decimal.Round(averageRating.Value, 2) : null,
            TotalReviews = totalReviews,
            RecentReviewsLast30Days = recentReviews
        };
    }

    private async Task<CaregiverDashboardSubscriptionResponse> GetSubscriptionAsync(Guid caregiverUserId, DateTime nowUtc)
    {
        var subscription = await repository.GetActiveSubscriptionAsync(caregiverUserId, nowUtc);
        if (subscription == null)
            return new CaregiverDashboardSubscriptionResponse();

        return new CaregiverDashboardSubscriptionResponse
        {
            HasActiveSubscription = true,
            UserSubscriptionId = subscription.Id,
            PlanName = subscription.SubscriptionPlan.Name,
            Status = subscription.Status,
            EndDate = subscription.EndDate,
            NeedsRenewal = subscription.EndDate <= nowUtc.AddDays(SubscriptionRenewalWindowDays)
        };
    }

    private static (DateOnly Today, DateTime DayStartUtc, DateTime DayEndUtc) GetCareTaskDayRange(DateTime nowUtc)
    {
        var timeZone = TimeZoneInfo.FindSystemTimeZoneById(CareTaskTimeZoneId);
        var today = DateOnly.FromDateTime(TimeZoneInfo.ConvertTimeFromUtc(nowUtc, timeZone));
        var localDayStart = DateTime.SpecifyKind(today.ToDateTime(TimeOnly.MinValue), DateTimeKind.Unspecified);
        var dayStartUtc = TimeZoneInfo.ConvertTimeToUtc(localDayStart, timeZone);
        return (today, dayStartUtc, dayStartUtc.AddDays(1));
    }
}
