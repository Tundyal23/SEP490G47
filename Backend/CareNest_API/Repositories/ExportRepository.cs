using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class ExportRepository : IExportRepository
{
    private readonly CareNestDbContext _db;

    public ExportRepository(CareNestDbContext db) => _db = db;

    public async Task<(decimal TotalRevenue, decimal CurrentMonthRevenue, int TotalSubscriptions, int CurrentMonthSubscriptions,
        int TotalCareRequests, int TotalApplications, int TotalBookings)> GetSummaryAsync(DateTime nowUtc)
    {
        var startOfMonth = new DateTime(nowUtc.Year, nowUtc.Month, 1, 0, 0, 0, DateTimeKind.Utc);
        var totalRevenue = await _db.Transactions.Where(transaction => !transaction.IsDeleted && transaction.Status == 1)
            .SumAsync(transaction => (decimal?)transaction.Amount) ?? 0;
        var currentRevenue = await _db.Transactions.Where(transaction => !transaction.IsDeleted && transaction.Status == 1 && transaction.CreatedAt >= startOfMonth)
            .SumAsync(transaction => (decimal?)transaction.Amount) ?? 0;

        return (totalRevenue, currentRevenue,
            await _db.UserSubscriptions.CountAsync(subscription => !subscription.IsDeleted),
            await _db.UserSubscriptions.CountAsync(subscription => !subscription.IsDeleted && subscription.CreatedAt >= startOfMonth),
            await _db.CareRequests.CountAsync(request => !request.IsDeleted),
            await _db.CareApplications.CountAsync(application => !application.IsDeleted),
            await _db.BookingRecords.CountAsync(booking => !booking.IsDeleted));
    }

    public Task<List<User>> GetUsersAsync() => _db.Users.AsNoTracking()
        .Include(user => user.UserRoles).ThenInclude(userRole => userRole.Role)
        .OrderByDescending(user => user.CreatedAt).ToListAsync();

    public Task<List<Transaction>> GetTransactionsAsync() => _db.Transactions.AsNoTracking()
        .Include(transaction => transaction.User).OrderByDescending(transaction => transaction.CreatedAt).ToListAsync();

    public Task<List<UserSubscription>> GetSubscriptionsAsync() => _db.UserSubscriptions.AsNoTracking()
        .Include(subscription => subscription.User).Include(subscription => subscription.SubscriptionPlan)
        .OrderByDescending(subscription => subscription.CreatedAt).ToListAsync();

    public Task<List<CareRequest>> GetCareRequestsAsync() => _db.CareRequests.AsNoTracking()
        .Include(request => request.FamilyProfile).ThenInclude(profile => profile.User)
        .Include(request => request.CareApplications)
        .OrderByDescending(request => request.CreatedAt).ToListAsync();

    public Task<List<CareApplication>> GetCareApplicationsAsync() => _db.CareApplications.AsNoTracking()
        .Include(application => application.CareRequest)
        .Include(application => application.CaregiverProfile).ThenInclude(profile => profile.User)
        .OrderByDescending(application => application.CreatedAt).ToListAsync();

    public Task<List<BookingRecord>> GetBookingsAsync() => _db.BookingRecords.AsNoTracking()
        .Include(booking => booking.FamilyProfile).ThenInclude(profile => profile.User)
        .Include(booking => booking.CaregiverProfile).ThenInclude(profile => profile.User)
        .Include(booking => booking.CareApplication).ThenInclude(application => application.CareRequest)
        .OrderByDescending(booking => booking.CreatedAt).ToListAsync();

    public Task<List<Report>> GetReportsAsync() => _db.Reports.AsNoTracking()
        .Include(report => report.ReporterUser).Include(report => report.HandledByNavigation)
        .OrderByDescending(report => report.CreatedAt).ToListAsync();
}
