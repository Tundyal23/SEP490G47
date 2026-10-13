using CareNest_API.Data;
using CareNest_API.DTOs.Dashboard;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class CaregiverDashboardRepository(CareNestDbContext db) : ICaregiverDashboardRepository
{
    public Task<CaregiverProfile?> GetProfileAsync(Guid caregiverUserId) =>
        db.CaregiverProfiles
            .AsNoTracking()
            .FirstOrDefaultAsync(profile =>
                profile.UserId == caregiverUserId &&
                !profile.IsDeleted &&
                !profile.User.IsDeleted);

    public async Task<CaregiverDashboardApplicationOverviewResponse> GetApplicationOverviewAsync(Guid caregiverProfileId)
    {
        var counts = await db.CareApplications
            .AsNoTracking()
            .Where(application => !application.IsDeleted && application.CaregiverProfileId == caregiverProfileId)
            .GroupBy(application => application.Status)
            .Select(group => new { Status = group.Key, Count = group.Count() })
            .ToListAsync();
        var byStatus = counts.ToDictionary(item => item.Status, item => item.Count);

        return new CaregiverDashboardApplicationOverviewResponse
        {
            Total = counts.Sum(item => item.Count),
            Pending = byStatus.GetValueOrDefault((int)CareApplicationStatus.Pending),
            Approved = byStatus.GetValueOrDefault((int)CareApplicationStatus.Approved),
            Rejected = byStatus.GetValueOrDefault((int)CareApplicationStatus.Rejected),
            Withdrawn = byStatus.GetValueOrDefault((int)CareApplicationStatus.Withdrawn)
        };
    }

    public async Task<CaregiverDashboardBookingOverviewResponse> GetBookingOverviewAsync(
        Guid caregiverProfileId,
        DateOnly currentDate)
    {
        var bookings = db.BookingRecords
            .AsNoTracking()
            .Where(booking => !booking.IsDeleted && booking.CaregiverProfileId == caregiverProfileId);
        var contracts = db.Contracts
            .AsNoTracking()
            .Where(contract => !contract.IsDeleted && contract.BookingRecord.CaregiverProfileId == caregiverProfileId);

        return new CaregiverDashboardBookingOverviewResponse
        {
            PendingConfirmation = await bookings.CountAsync(booking =>
                booking.Status == (int)BookingStatus.PendingCaregiverConfirmation),
            Upcoming = await bookings.CountAsync(booking =>
                booking.Status == (int)BookingStatus.Confirmed &&
                booking.StartDate > currentDate &&
                booking.Contracts.Any(contract =>
                    !contract.IsDeleted && contract.Status == (int)ContractStatus.FullySigned)),
            Active = await bookings.CountAsync(booking =>
                booking.Status == (int)BookingStatus.Confirmed &&
                booking.StartDate <= currentDate &&
                (!booking.EndDate.HasValue || booking.EndDate.Value >= currentDate) &&
                booking.Contracts.Any(contract =>
                    !contract.IsDeleted && contract.Status == (int)ContractStatus.FullySigned)),
            PendingAgreementSignatures = await contracts.CountAsync(contract =>
                contract.Status == (int)ContractStatus.PendingSignatures &&
                !contract.SignedByCaregiver &&
                contract.BookingRecord.Status == (int)BookingStatus.Confirmed)
        };
    }

    public Task<CaregiverDashboardBookingActionResponse?> GetNextBookingActionAsync(Guid caregiverProfileId) =>
        db.BookingRecords
            .AsNoTracking()
            .Where(booking =>
                !booking.IsDeleted &&
                booking.CaregiverProfileId == caregiverProfileId &&
                booking.Status == (int)BookingStatus.PendingCaregiverConfirmation)
            .OrderBy(booking => booking.CreatedAt)
            .Select(booking => new CaregiverDashboardBookingActionResponse
            {
                BookingId = booking.Id,
                CareRequestId = booking.CareApplication.CareRequestId,
                CareRequestTitle = booking.CareApplication.CareRequest.Title,
                FamilyName = (booking.FamilyProfile.User.FirstName + " " + booking.FamilyProfile.User.LastName).Trim(),
                StartDate = booking.StartDate,
                EndDate = booking.EndDate,
                CreatedAt = booking.CreatedAt
            })
            .FirstOrDefaultAsync();

    public Task<CaregiverDashboardAgreementActionResponse?> GetNextAgreementSignatureAsync(Guid caregiverProfileId) =>
        db.Contracts
            .AsNoTracking()
            .Where(contract =>
                !contract.IsDeleted &&
                contract.BookingRecord.CaregiverProfileId == caregiverProfileId &&
                contract.BookingRecord.Status == (int)BookingStatus.Confirmed &&
                contract.Status == (int)ContractStatus.PendingSignatures &&
                !contract.SignedByCaregiver)
            .OrderBy(contract => contract.CreatedAt)
            .Select(contract => new CaregiverDashboardAgreementActionResponse
            {
                ContractId = contract.Id,
                BookingId = contract.BookingRecordId,
                CareRequestId = contract.BookingRecord.CareApplication.CareRequestId,
                CareRequestTitle = contract.BookingRecord.CareApplication.CareRequest.Title,
                FamilyName = (contract.BookingRecord.FamilyProfile.User.FirstName + " " + contract.BookingRecord.FamilyProfile.User.LastName).Trim(),
                StartDate = contract.BookingRecord.StartDate,
                EndDate = contract.BookingRecord.EndDate,
                CreatedAt = contract.CreatedAt
            })
            .FirstOrDefaultAsync();

    public async Task<CaregiverDashboardCareTaskOverviewResponse> GetCareTaskOverviewAsync(
        Guid caregiverUserId,
        DateTime dayStartUtc,
        DateTime dayEndUtc)
    {
        var counts = await db.CareTaskOccurrences
            .AsNoTracking()
            .Where(occurrence =>
                !occurrence.IsDeleted &&
                !occurrence.CareTaskTemplate.IsDeleted &&
                occurrence.CareTaskTemplate.Contract.BookingRecord.CaregiverProfile.UserId == caregiverUserId &&
                occurrence.ScheduledStartAtUtc >= dayStartUtc &&
                occurrence.ScheduledStartAtUtc < dayEndUtc)
            .GroupBy(occurrence => occurrence.Status)
            .Select(group => new { Status = group.Key, Count = group.Count() })
            .ToListAsync();
        var byStatus = counts.ToDictionary(item => item.Status, item => item.Count);

        return new CaregiverDashboardCareTaskOverviewResponse
        {
            Pending = byStatus.GetValueOrDefault((byte)CareTaskOccurrenceStatus.Pending),
            Completed = byStatus.GetValueOrDefault((byte)CareTaskOccurrenceStatus.Completed),
            Overdue = byStatus.GetValueOrDefault((byte)CareTaskOccurrenceStatus.Overdue),
            Missed = byStatus.GetValueOrDefault((byte)CareTaskOccurrenceStatus.Missed)
        };
    }

    public Task<CaregiverDashboardNextCareTaskResponse?> GetNextCareTaskAsync(Guid caregiverUserId, DateTime nowUtc) =>
        db.CareTaskOccurrences
            .AsNoTracking()
            .Where(occurrence =>
                !occurrence.IsDeleted &&
                !occurrence.CareTaskTemplate.IsDeleted &&
                occurrence.CareTaskTemplate.Contract.BookingRecord.CaregiverProfile.UserId == caregiverUserId &&
                occurrence.Status == (byte)CareTaskOccurrenceStatus.Pending &&
                (!occurrence.ScheduledEndAtUtc.HasValue || occurrence.ScheduledEndAtUtc > nowUtc))
            .OrderBy(occurrence => occurrence.ScheduledStartAtUtc)
            .Select(occurrence => new CaregiverDashboardNextCareTaskResponse
            {
                OccurrenceId = occurrence.Id,
                ContractId = occurrence.CareTaskTemplate.ContractId,
                Title = occurrence.CareTaskTemplate.Title,
                ScheduledStartAtUtc = occurrence.ScheduledStartAtUtc,
                ScheduledEndAtUtc = occurrence.ScheduledEndAtUtc,
                Status = occurrence.Status
            })
            .FirstOrDefaultAsync();

    public async Task<(decimal? AverageRating, int TotalReviews, int RecentReviews)> GetRatingOverviewAsync(
        Guid caregiverUserId,
        DateTime recentSinceUtc)
    {
        var reviews = db.Reviews
            .AsNoTracking()
            .Where(review =>
                !review.IsDeleted &&
                review.IsVisible &&
                review.RevieweeUserId == caregiverUserId);
        var total = await reviews.CountAsync();
        var average = total == 0 ? null : await reviews.AverageAsync(review => (decimal?)review.Rating);
        var recent = await reviews.CountAsync(review => review.CreatedAt >= recentSinceUtc);
        return (average, total, recent);
    }

    public Task<UserSubscription?> GetActiveSubscriptionAsync(Guid caregiverUserId, DateTime nowUtc) =>
        db.UserSubscriptions
            .AsNoTracking()
            .Include(subscription => subscription.SubscriptionPlan)
            .Where(subscription =>
                !subscription.IsDeleted &&
                subscription.UserId == caregiverUserId &&
                subscription.Status == (int)UserSubscriptionStatus.Active &&
                subscription.EndDate >= nowUtc)
            .OrderByDescending(subscription => subscription.EndDate)
            .FirstOrDefaultAsync();
}
