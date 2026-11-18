using CareNest_API.Data;
using CareNest_API.DTOs.CareApplication;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class ManagerApplicationBookingRepository : IManagerApplicationBookingRepository
{
    private readonly CareNestDbContext _db;

    public ManagerApplicationBookingRepository(CareNestDbContext db) => _db = db;

    public async Task<(List<CareApplication> Items, int Total)> GetApplicationsAsync(
        ManagerApplicationListQuery query,
        DateOnly currentDate)
    {
        var applications = BuildApplicationQuery();

        if (query.Status.HasValue)
            applications = applications.Where(application => application.Status == query.Status.Value);
        if (query.CareRequestId.HasValue)
            applications = applications.Where(application => application.CareRequestId == query.CareRequestId.Value);
        if (query.FamilyUserId.HasValue)
            applications = applications.Where(application => application.CareRequest.FamilyProfile.UserId == query.FamilyUserId.Value);
        if (query.CaregiverUserId.HasValue)
            applications = applications.Where(application => application.CaregiverProfile.UserId == query.CaregiverUserId.Value);
        if (query.FromDateUtc.HasValue)
            applications = applications.Where(application => application.CreatedAt >= query.FromDateUtc.Value);
        if (query.ToDateUtc.HasValue)
            applications = applications.Where(application => application.CreatedAt <= query.ToDateUtc.Value);

        if (!string.IsNullOrWhiteSpace(query.Search))
        {
            var search = query.Search.Trim();
            applications = applications.Where(application =>
                application.CareRequest.Title.Contains(search) ||
                application.CareRequest.FamilyProfile.User.Email.Contains(search) ||
                application.CaregiverProfile.User.Email.Contains(search) ||
                (application.CareRequest.FamilyProfile.User.FirstName + " " + application.CareRequest.FamilyProfile.User.LastName).Contains(search) ||
                (application.CaregiverProfile.User.FirstName + " " + application.CaregiverProfile.User.LastName).Contains(search));
        }

        var total = await applications.CountAsync();
        var items = await applications
            .OrderByDescending(application => application.CreatedAt)
            .ThenBy(application => application.Id)
            .Skip((query.Page - 1) * query.PageSize)
            .Take(query.PageSize)
            .Include(application => application.CareRequest)
                .ThenInclude(request => request.FamilyProfile)
                    .ThenInclude(profile => profile.User)
            .Include(application => application.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .Include(application => application.BookingRecords)
                .ThenInclude(booking => booking.Contracts)
            .AsSplitQuery()
            .ToListAsync();

        return (items, total);
    }

    public Task<CareApplication?> GetApplicationByIdAsync(Guid applicationId) =>
        BuildApplicationQuery()
            .Where(application => application.Id == applicationId)
            .Include(application => application.CareRequest)
                .ThenInclude(request => request.FamilyProfile)
                    .ThenInclude(profile => profile.User)
            .Include(application => application.CareRequest)
                .ThenInclude(request => request.CareScheduleRequirements)
            .Include(application => application.CareRequest)
                .ThenInclude(request => request.CareRequirements)
                    .ThenInclude(requirement => requirement.Skill)
            .Include(application => application.CareRequest)
                .ThenInclude(request => request.ElderProfile)
            .Include(application => application.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .Include(application => application.BookingRecords)
                .ThenInclude(booking => booking.Contracts)
            .AsSplitQuery()
            .FirstOrDefaultAsync();

    public async Task<(List<BookingRecord> Items, int Total)> GetBookingsAsync(
        ManagerBookingListQuery query,
        DateOnly currentDate)
    {
        var bookings = BuildBookingQuery();

        if (query.CareRequestId.HasValue)
            bookings = bookings.Where(booking => booking.CareApplication.CareRequestId == query.CareRequestId.Value);
        if (query.FamilyUserId.HasValue)
            bookings = bookings.Where(booking => booking.FamilyProfile.UserId == query.FamilyUserId.Value);
        if (query.CaregiverUserId.HasValue)
            bookings = bookings.Where(booking => booking.CaregiverProfile.UserId == query.CaregiverUserId.Value);
        if (query.Confirmed.HasValue)
        {
            bookings = query.Confirmed.Value
                ? bookings.Where(booking => booking.Status == (int)BookingStatus.Confirmed)
                : bookings.Where(booking => booking.Status != (int)BookingStatus.Confirmed);
        }
        if (query.StartFrom.HasValue)
            bookings = bookings.Where(booking => booking.StartDate >= query.StartFrom.Value);
        if (query.StartTo.HasValue)
            bookings = bookings.Where(booking => booking.StartDate <= query.StartTo.Value);

        var lifecycle = NormalizeLifecycle(query.Lifecycle);
        bookings = lifecycle switch
        {
            "pending_confirmation" => bookings.Where(booking =>
                booking.Status == (int)BookingStatus.PendingCaregiverConfirmation),
            "declined" => bookings.Where(booking => booking.Status == (int)BookingStatus.Declined),
            "upcoming" => bookings.Where(booking =>
                booking.Status == (int)BookingStatus.Confirmed && booking.StartDate > currentDate),
            "active" => bookings.Where(booking =>
                booking.Status == (int)BookingStatus.Confirmed &&
                booking.StartDate <= currentDate && (!booking.EndDate.HasValue || booking.EndDate >= currentDate)),
            "completed" => bookings.Where(booking =>
                booking.Status == (int)BookingStatus.Confirmed &&
                booking.EndDate.HasValue && booking.EndDate < currentDate),
            _ => bookings
        };

        if (!string.IsNullOrWhiteSpace(query.Search))
        {
            var search = query.Search.Trim();
            bookings = bookings.Where(booking =>
                booking.CareApplication.CareRequest.Title.Contains(search) ||
                booking.FamilyProfile.User.Email.Contains(search) ||
                booking.CaregiverProfile.User.Email.Contains(search) ||
                (booking.FamilyProfile.User.FirstName + " " + booking.FamilyProfile.User.LastName).Contains(search) ||
                (booking.CaregiverProfile.User.FirstName + " " + booking.CaregiverProfile.User.LastName).Contains(search));
        }

        var total = await bookings.CountAsync();
        var items = await bookings
            .OrderByDescending(booking => booking.CreatedAt)
            .ThenBy(booking => booking.Id)
            .Skip((query.Page - 1) * query.PageSize)
            .Take(query.PageSize)
            .Include(booking => booking.FamilyProfile)
                .ThenInclude(profile => profile.User)
            .Include(booking => booking.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .Include(booking => booking.CareApplication)
                .ThenInclude(application => application.CareRequest)
            .Include(booking => booking.Contracts)
            .AsSplitQuery()
            .ToListAsync();

        return (items, total);
    }

    public Task<BookingRecord?> GetBookingByIdAsync(Guid bookingId) =>
        BuildBookingQuery()
            .Where(booking => booking.Id == bookingId)
            .Include(booking => booking.FamilyProfile)
                .ThenInclude(profile => profile.User)
            .Include(booking => booking.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .Include(booking => booking.CareApplication)
                .ThenInclude(application => application.CareRequest)
            .Include(booking => booking.Contracts)
            .AsSplitQuery()
            .FirstOrDefaultAsync();

    public async Task<ManagerApplicationBookingOverviewResponse> GetOverviewAsync(DateOnly currentDate)
    {
        var applications = _db.CareApplications.AsNoTracking().Where(application => !application.IsDeleted);
        var bookings = _db.BookingRecords.AsNoTracking().Where(booking => !booking.IsDeleted);

        return new ManagerApplicationBookingOverviewResponse
        {
            TotalApplications = await applications.CountAsync(),
            PendingApplications = await applications.CountAsync(application => application.Status == (int)CareApplicationStatus.Pending),
            ApprovedApplications = await applications.CountAsync(application => application.Status == (int)CareApplicationStatus.Approved),
            RejectedApplications = await applications.CountAsync(application => application.Status == (int)CareApplicationStatus.Rejected),
            WithdrawnApplications = await applications.CountAsync(application => application.Status == (int)CareApplicationStatus.Withdrawn),
            ApprovedApplicationsWithoutBooking = await applications.CountAsync(application =>
                application.Status == (int)CareApplicationStatus.Approved &&
                !application.BookingRecords.Any(booking => !booking.IsDeleted)),
            TotalBookings = await bookings.CountAsync(),
            PendingConfirmationBookings = await bookings.CountAsync(booking =>
                booking.Status == (int)BookingStatus.PendingCaregiverConfirmation),
            UpcomingBookings = await bookings.CountAsync(booking =>
                booking.Status == (int)BookingStatus.Confirmed && booking.StartDate > currentDate),
            ActiveBookings = await bookings.CountAsync(booking =>
                booking.Status == (int)BookingStatus.Confirmed &&
                booking.StartDate <= currentDate && (!booking.EndDate.HasValue || booking.EndDate >= currentDate)),
            CompletedBookings = await bookings.CountAsync(booking =>
                booking.Status == (int)BookingStatus.Confirmed &&
                booking.EndDate.HasValue && booking.EndDate < currentDate)
        };
    }

    private IQueryable<CareApplication> BuildApplicationQuery() =>
        _db.CareApplications.AsNoTracking().Where(application => !application.IsDeleted);

    private IQueryable<BookingRecord> BuildBookingQuery() =>
        _db.BookingRecords.AsNoTracking().Where(booking => !booking.IsDeleted);

    private static string? NormalizeLifecycle(string? lifecycle)
    {
        if (string.IsNullOrWhiteSpace(lifecycle))
            return null;

        return lifecycle.Trim().ToLowerInvariant() switch
        {
            "pendingconfirmation" or "pending_confirmation" => "pending_confirmation",
            "declined" => "declined",
            "upcoming" => "upcoming",
            "active" => "active",
            "completed" => "completed",
            _ => throw new ArgumentException("Lifecycle không hợp lệ. Dùng pending_confirmation, declined, upcoming, active hoặc completed.")
        };
    }
}
