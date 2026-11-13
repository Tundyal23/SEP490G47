using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class ReviewRepository(CareNestDbContext db) : IReviewRepository
{
    public Task<FamilyProfile?> GetFamilyProfileAsync(Guid familyUserId) =>
        db.FamilyProfiles
            .Include(profile => profile.User)
            .FirstOrDefaultAsync(profile =>
                profile.UserId == familyUserId && !profile.IsDeleted && !profile.User.IsDeleted);

    public Task<BookingRecord?> GetBookingForFamilyAsync(Guid bookingRecordId, Guid familyUserId) =>
        BookingDetailQuery().FirstOrDefaultAsync(booking =>
            booking.Id == bookingRecordId &&
            booking.FamilyProfile.UserId == familyUserId &&
            !booking.IsDeleted);

    public async Task<(List<BookingRecord> Items, int Total)> GetEligibleBookingsForFamilyAsync(
        Guid familyUserId, DateOnly completedBefore, int skip, int take)
    {
        var query = BookingDetailQuery()
            .Where(booking =>
                !booking.IsDeleted &&
                booking.FamilyProfile.UserId == familyUserId &&
                booking.EndDate.HasValue && booking.EndDate.Value < completedBefore &&
                booking.FamilyConfirmedAt.HasValue && booking.CaregiverConfirmedAt.HasValue &&
                booking.Contracts.Any(contract =>
                    !contract.IsDeleted && contract.SignedByFamily && contract.SignedByCaregiver));

        var total = await query.CountAsync();
        var items = await query
            .OrderByDescending(booking => booking.EndDate)
            .ThenByDescending(booking => booking.Id)
            .Skip(skip)
            .Take(take)
            .ToListAsync();

        return (items, total);
    }

    public Task<Review?> GetReviewForFamilyAsync(Guid reviewId, Guid familyUserId) =>
        ReviewDetailQuery().FirstOrDefaultAsync(review =>
            review.Id == reviewId &&
            !review.IsDeleted &&
            review.ReviewerUserId == familyUserId &&
            review.BookingRecord.FamilyProfile.UserId == familyUserId);

    public async Task<(List<Review> Items, int Total)> GetReviewsForFamilyAsync(Guid familyUserId, int skip, int take)
    {
        var query = ReviewDetailQuery().Where(review =>
            !review.IsDeleted &&
            review.ReviewerUserId == familyUserId &&
            review.BookingRecord.FamilyProfile.UserId == familyUserId);

        var total = await query.CountAsync();
        var items = await query
            .OrderByDescending(review => review.CreatedAt)
            .ThenByDescending(review => review.Id)
            .Skip(skip)
            .Take(take)
            .ToListAsync();

        return (items, total);
    }

    public Task<CaregiverProfile?> GetCaregiverProfileAsync(Guid caregiverProfileId) =>
        db.CaregiverProfiles
            .Include(profile => profile.User)
            .FirstOrDefaultAsync(profile =>
                profile.Id == caregiverProfileId && !profile.IsDeleted && !profile.User.IsDeleted);

    public Task<CaregiverProfile?> GetCaregiverProfileByUserIdAsync(Guid caregiverUserId) =>
        db.CaregiverProfiles
            .Include(profile => profile.User)
            .FirstOrDefaultAsync(profile =>
                profile.UserId == caregiverUserId && !profile.IsDeleted && !profile.User.IsDeleted);

    public async Task<(List<Review> Items, int Total)> GetVisibleReviewsForCaregiverAsync(
        Guid caregiverProfileId, int skip, int take)
    {
        var query = ReviewDetailQuery().Where(review =>
            !review.IsDeleted &&
            review.IsVisible &&
            review.BookingRecord.CaregiverProfileId == caregiverProfileId);

        var total = await query.CountAsync();
        var items = await query
            .OrderByDescending(review => review.CreatedAt)
            .ThenByDescending(review => review.Id)
            .Skip(skip)
            .Take(take)
            .ToListAsync();

        return (items, total);
    }

    public async Task<(decimal? AverageRating, int TotalReviews)> GetVisibleReviewSummaryAsync(Guid caregiverUserId)
    {
        var query = db.Reviews.Where(review =>
            !review.IsDeleted && review.IsVisible && review.RevieweeUserId == caregiverUserId);
        var total = await query.CountAsync();
        var average = total == 0 ? null : await query.AverageAsync(review => (decimal?)review.Rating);
        return (average, total);
    }

    public async Task<(List<Review> Items, int Total)> GetMyVisibleReviewsForCaregiverAsync(
        Guid caregiverProfileId,
        int? rating,
        DateOnly? fromDate,
        DateOnly? toDate,
        int skip,
        int take)
    {
        var query = ReviewDetailQuery().Where(review =>
            !review.IsDeleted &&
            review.IsVisible &&
            review.BookingRecord.CaregiverProfileId == caregiverProfileId);

        if (rating.HasValue)
            query = query.Where(review => review.Rating == rating.Value);
        if (fromDate.HasValue)
        {
            var fromUtc = fromDate.Value.ToDateTime(TimeOnly.MinValue, DateTimeKind.Utc);
            query = query.Where(review => review.CreatedAt >= fromUtc);
        }
        if (toDate.HasValue)
        {
            var untilUtc = toDate.Value.AddDays(1).ToDateTime(TimeOnly.MinValue, DateTimeKind.Utc);
            query = query.Where(review => review.CreatedAt < untilUtc);
        }

        var total = await query.CountAsync();
        var items = await query
            .OrderByDescending(review => review.CreatedAt)
            .ThenByDescending(review => review.Id)
            .Skip(skip)
            .Take(take)
            .ToListAsync();

        return (items, total);
    }

    public async Task<(decimal? AverageRating, int TotalReviews, List<(int Rating, int Count)> Distribution)>
        GetMyVisibleReviewSummaryForCaregiverAsync(Guid caregiverUserId)
    {
        var query = db.Reviews.Where(review =>
            !review.IsDeleted && review.IsVisible && review.RevieweeUserId == caregiverUserId);
        var total = await query.CountAsync();
        var average = total == 0 ? null : await query.AverageAsync(review => (decimal?)review.Rating);
        var distribution = await query
            .GroupBy(review => review.Rating)
            .Select(group => new { Rating = group.Key, Count = group.Count() })
            .ToListAsync();

        return (average, total, distribution.Select(item => (item.Rating, item.Count)).ToList());
    }

    public void Add(Review review) => db.Reviews.Add(review);

    public Task SaveChangesAsync() => db.SaveChangesAsync();

    private IQueryable<BookingRecord> BookingDetailQuery() =>
        db.BookingRecords
            .Include(booking => booking.FamilyProfile)
                .ThenInclude(profile => profile.User)
            .Include(booking => booking.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .Include(booking => booking.Contracts.Where(contract => !contract.IsDeleted))
            .Include(booking => booking.Reviews.Where(review => !review.IsDeleted))
            .AsSplitQuery();

    private IQueryable<Review> ReviewDetailQuery() =>
        db.Reviews
            .Include(review => review.ReviewerUser)
            .Include(review => review.RevieweeUser)
            .Include(review => review.BookingRecord)
                .ThenInclude(booking => booking.FamilyProfile)
            .Include(review => review.BookingRecord)
                .ThenInclude(booking => booking.CaregiverProfile)
                    .ThenInclude(profile => profile.User)
            .Include(review => review.BookingRecord)
                .ThenInclude(booking => booking.CareApplication)
                    .ThenInclude(application => application.CareRequest)
            .AsSplitQuery();
}
