using CareNest_API.Data;
using CareNest_API.DTOs.Dashboard;
using CareNest_API.Enums;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;
    public class DashboardRepository : IDashboardRepository
    {
    private readonly CareNestDbContext _db;

    public DashboardRepository(CareNestDbContext db)
    {
        _db = db;
    }

    public async Task<int> GetTotalUsersCountAsync() =>
        await _db.Users.CountAsync(u => !u.IsDeleted);

    public async Task<int> GetUserCountByRoleAsync(string roleName) =>
        await _db.Users.CountAsync(u => !u.IsDeleted &&
            u.UserRoles.Any(ur => !ur.IsDeleted && ur.Role.Name == roleName));

    public async Task<int> GetUserCountByStatusAsync(int status) =>
        await _db.Users.CountAsync(u => !u.IsDeleted && u.Status == status);

    public async Task<int> GetPendingVerificationCountAsync() =>
       await _db.VerificationRequests
           .AsNoTracking()
           .CountAsync(v => !v.IsDeleted && v.Status == (int)CaregiverVerificationRequestStatus.Pending);

    public async Task<int> GetActiveCareRequestCountAsync() =>
        await _db.CareRequests
            .AsNoTracking()
            .CountAsync(j => !j.IsDeleted && j.Status == 1);
    public async Task<int> GetTotalContractsCountAsync() =>
       await _db.Contracts
           .AsNoTracking()
           .CountAsync(c => !c.IsDeleted);
    public async Task<int> GetPendingCareRequestCountAsync() =>
        await _db.CareRequests
            .AsNoTracking()
            .CountAsync(j => !j.IsDeleted && j.ModerationStatus == (int)CareRequestModerationStatus.Pending);
    public async Task<int> GetPendingReportsCountAsync() =>
       await _db.Reports
           .AsNoTracking()
           .CountAsync(r => !r.IsDeleted && r.Status == 0);
    public async Task<List<DateTime>> GetPendingVerificationDatesSinceAsync(DateTime startDateUtc) =>
        await _db.VerificationRequests
            .AsNoTracking()
            .Where(v => !v.IsDeleted
                        && v.Status == (int)CaregiverVerificationRequestStatus.Pending
                        && v.CreatedAt >= startDateUtc)
            .Select(v => v.CreatedAt)
            .ToListAsync();

    public async Task<List<DateTime>> GetPendingCareRequestDatesSinceAsync(DateTime startDateUtc) =>
       await _db.CareRequests
           .AsNoTracking()
           .Where(j => !j.IsDeleted
                       && j.ModerationStatus == (int)CareRequestModerationStatus.Pending
                       && j.CreatedAt >= startDateUtc)
           .Select(j => j.CreatedAt)
           .ToListAsync();
    public async Task<List<DateTime>> GetPendingReportDatesSinceAsync(DateTime startDateUtc) =>
        await _db.Reports
            .AsNoTracking()
            .Where(r => !r.IsDeleted && r.Status == 0 && r.CreatedAt >= startDateUtc)
            .Select(r => r.CreatedAt)
            .ToListAsync();
    public async Task<List<DashboardModerationEventQueryDto>> GetVerificationModerationEventsSinceAsync(DateTime startDateUtc) =>
        await _db.VerificationRequests
            .AsNoTracking()
            .Where(v => !v.IsDeleted
                        && v.ReviewedAt.HasValue
                        && v.ReviewedAt.Value >= startDateUtc
                        && (v.Status == (int)CaregiverVerificationRequestStatus.Approved
                            || v.Status == (int)CaregiverVerificationRequestStatus.Rejected))
            .Select(v => new DashboardModerationEventQueryDto
            {
                Date = v.ReviewedAt!.Value,
                Status = v.Status
            })
            .ToListAsync();

    public async Task<List<DashboardModerationEventQueryDto>> GetCareRequestModerationEventsSinceAsync(DateTime startDateUtc) =>
        await _db.CareRequests
            .AsNoTracking()
            .Where(j => !j.IsDeleted
                        && j.ModeratedAt.HasValue
                        && j.ModeratedAt.Value >= startDateUtc
                        && (j.ModerationStatus == (int)CareRequestModerationStatus.Approved
                            || j.ModerationStatus == (int)CareRequestModerationStatus.Rejected))
            .Select(j => new DashboardModerationEventQueryDto
            {
                Date = j.ModeratedAt!.Value,
                Status = j.ModerationStatus
            })
            .ToListAsync();

    public async Task<List<DateTime>> GetUserCreatedDatesSinceAsync(DateTime startDateUtc) =>
        await _db.Users
            .AsNoTracking()
            .Where(u => !u.IsDeleted && u.CreatedAt >= startDateUtc)
            .Select(u => u.CreatedAt)
            .ToListAsync();

    public async Task<decimal> GetTotalRevenueAsync() =>
        await _db.Transactions
            .AsNoTracking()
            .Where(t => !t.IsDeleted && t.Status == 1)
            .SumAsync(t => (decimal?)t.Amount) ?? 0;



    public async Task<List<DashboardMonthlyRevenueQueryDto>> GetMonthlyRevenueAsync(int months = 12)
    {
        var since = DateTime.UtcNow.AddMonths(-months);
        return await _db.Transactions
            .AsNoTracking()
            .Where(t => !t.IsDeleted && t.Status == 1 && t.CreatedAt >= since)
            .GroupBy(t => new { t.CreatedAt.Year, t.CreatedAt.Month })
            .Select(g => new DashboardMonthlyRevenueQueryDto
            {
                Year = g.Key.Year,
                Month = g.Key.Month,
                Revenue = g.Sum(t => t.Amount)
            })
            .OrderBy(x => x.Year)
            .ThenBy(x => x.Month)
            .ToListAsync();
    }

    public async Task<List<DashboardRecentTransactionQueryDto>> GetRecentTransactionsAsync(int count = 5) =>
        await _db.Transactions
            .AsNoTracking()
            .Where(t => !t.IsDeleted)
            .OrderByDescending(t => t.CreatedAt)
            .Take(count)
            .Select(t => new DashboardRecentTransactionQueryDto
            {
                Id = t.Id,
                Amount = t.Amount,
                Status = t.Status,
                Type = t.Type,
                Description = t.Description,
                CreatedAt = t.CreatedAt,
                UserName = (t.User.FirstName ?? "") + " " + (t.User.LastName ?? ""),
                UserEmail = t.User.Email
            })
            .ToListAsync();

    public async Task<List<DashboardRevenueEventQueryDto>> GetCompletedTransactionEventsSinceAsync(DateTime startDateUtc) =>
        await _db.Transactions
            .AsNoTracking()
            .Where(t => !t.IsDeleted && t.Status == 1 && t.CreatedAt >= startDateUtc)
            .Select(t => new DashboardRevenueEventQueryDto
            {
                Date = t.CreatedAt,
                Revenue = t.Amount
            })
            .ToListAsync();

    public async Task<int> GetTotalSubscriptionsAsync() =>
        await _db.UserSubscriptions.CountAsync(s => !s.IsDeleted);

    public async Task<int> GetActiveSubscriptionsAsync() =>
       await _db.UserSubscriptions.CountAsync(s => !s.IsDeleted && s.Status == 1);

    public async Task<int> GetExpiredSubscriptionsAsync() =>
       await _db.UserSubscriptions.CountAsync(s => !s.IsDeleted && s.Status == 0);

    public async Task<List<DashboardMonthlySubscriptionQueryDto>> GetMonthlySubscriptionsAsync(int months = 12)
    {
        var since = DateTime.UtcNow.AddMonths(-months);
        return await _db.UserSubscriptions
            .AsNoTracking()
            .Where(s => !s.IsDeleted && s.CreatedAt >= since)
            .GroupBy(s => new { s.CreatedAt.Year, s.CreatedAt.Month })
            .Select(g => new DashboardMonthlySubscriptionQueryDto
            {
                Year = g.Key.Year,
                Month = g.Key.Month,
                Count = g.Count()
            })
            .OrderBy(x => x.Year)
            .ThenBy(x => x.Month)
            .ToListAsync();
    }

    public async Task<List<DateTime>> GetCreatedSubscriptionDatesSinceAsync(DateTime startDateUtc) =>
        await _db.UserSubscriptions
            .AsNoTracking()
            .Where(s => !s.IsDeleted && s.CreatedAt >= startDateUtc)
            .Select(s => s.CreatedAt)
            .ToListAsync();
}

