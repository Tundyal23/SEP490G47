using CareNest_API.Data;
using CareNest_API.DTOs.Dashboard;
using CareNest_API.Enums;
using CareNest_API.Helpers;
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

    public async Task<DashboardManagerCareOperationsQueryDto> GetManagerCareOperationsAsync(DateOnly currentDate)
    {
        var careRequests = _db.CareRequests
            .AsNoTracking()
            .Where(request => !request.IsDeleted);
        var applications = _db.CareApplications
            .AsNoTracking()
            .Where(application => !application.IsDeleted);
        var bookings = _db.BookingRecords
            .AsNoTracking()
            .Where(booking => !booking.IsDeleted);

        return new DashboardManagerCareOperationsQueryDto
        {
            TotalCareRequests = await careRequests.CountAsync(),
            PendingModerationCareRequests = await careRequests.CountAsync(request =>
                request.ModerationStatus == (int)CareRequestModerationStatus.Pending),
            PublicCareRequests = await careRequests.CountAsync(request =>
                request.Status == (int)CareRequestStatus.Public &&
                request.ModerationStatus == (int)CareRequestModerationStatus.Approved),
            HiddenCareRequests = await careRequests.CountAsync(request =>
                request.Status == (int)CareRequestStatus.Hidden),
            ExpiredCareRequests = await careRequests.CountAsync(request =>
                request.Status == (int)CareRequestStatus.Expired),
            RejectedCareRequests = await careRequests.CountAsync(request =>
                request.ModerationStatus == (int)CareRequestModerationStatus.Rejected),
            TotalApplications = await applications.CountAsync(),
            PendingApplications = await applications.CountAsync(application =>
                application.Status == (int)CareApplicationStatus.Pending),
            ApprovedApplications = await applications.CountAsync(application =>
                application.Status == (int)CareApplicationStatus.Approved),
            RejectedApplications = await applications.CountAsync(application =>
                application.Status == (int)CareApplicationStatus.Rejected),
            WithdrawnApplications = await applications.CountAsync(application =>
                application.Status == (int)CareApplicationStatus.Withdrawn),
            TotalBookings = await bookings.CountAsync(),
            ConfirmedBookings = await bookings.CountAsync(booking =>
                booking.FamilyConfirmedAt.HasValue && booking.CaregiverConfirmedAt.HasValue),
            UpcomingBookings = await bookings.CountAsync(booking => booking.StartDate > currentDate),
            ActiveBookings = await bookings.CountAsync(booking =>
                booking.StartDate <= currentDate &&
                (!booking.EndDate.HasValue || booking.EndDate.Value >= currentDate))
        };
    }

    public async Task<DashboardManagerContractOverviewQueryDto> GetManagerContractOverviewAsync(DateOnly currentDate)
    {
        var contracts = _db.Contracts
            .AsNoTracking()
            .Where(contract => !contract.IsDeleted);

        return new DashboardManagerContractOverviewQueryDto
        {
            TotalContracts = await contracts.CountAsync(),
            FullySignedContracts = await contracts.CountAsync(contract =>
                contract.SignedByFamily && contract.SignedByCaregiver),
            PendingSignatureContracts = await contracts.CountAsync(contract =>
                !contract.SignedByFamily || !contract.SignedByCaregiver),
            ActiveContracts = await contracts.CountAsync(contract =>
                contract.SignedByFamily &&
                contract.SignedByCaregiver &&
                contract.BookingRecord.StartDate <= currentDate &&
                (!contract.BookingRecord.EndDate.HasValue || contract.BookingRecord.EndDate.Value >= currentDate)),
            CompletedContracts = await contracts.CountAsync(contract =>
                contract.SignedByFamily &&
                contract.SignedByCaregiver &&
                contract.BookingRecord.EndDate.HasValue &&
                contract.BookingRecord.EndDate.Value < currentDate)
        };
    }

    public Task<int> GetEscalatedReportsCountAsync() =>
        _db.Reports
            .AsNoTracking()
            .CountAsync(report => !report.IsDeleted && report.Status == ReportWorkflowStatus.Escalated);

    public async Task<DashboardManagerActivityOverviewQueryDto> GetManagerActivityOverviewAsync(DateTime nowUtc)
    {
        var activities = await _db.AuditLogs
            .AsNoTracking()
            .Where(log => !log.IsDeleted)
            .OrderByDescending(log => log.CreatedAt)
            .Take(8)
            .Select(log => new DashboardManagerRecentActivityQueryDto
            {
                Action = log.Action,
                EntityType = log.EntityType,
                ActorName = log.User == null
                    ? null
                    : (log.User.FirstName + " " + log.User.LastName).Trim(),
                CreatedAt = log.CreatedAt
            })
            .ToListAsync();

        return new DashboardManagerActivityOverviewQueryDto
        {
            ActivitiesLast24Hours = await _db.AuditLogs.CountAsync(log =>
                !log.IsDeleted && log.CreatedAt >= nowUtc.AddDays(-1)),
            ActivitiesLast7Days = await _db.AuditLogs.CountAsync(log =>
                !log.IsDeleted && log.CreatedAt >= nowUtc.AddDays(-7)),
            RecentActivities = activities
        };
    }

    public async Task<DashboardAdminGovernanceQueryDto> GetAdminGovernanceDashboardAsync(DateTime nowUtc)
    {
        var sevenDaysAgo = nowUtc.AddDays(-7);
        var oneDayAgo = nowUtc.AddDays(-1);

        var activeRoles = _db.UserRoles
            .AsNoTracking()
            .Where(link => !link.IsDeleted && !link.Role.IsDeleted);
        var announcementRows = await _db.Notifications
            .AsNoTracking()
            .Where(notification => notification.RelatedEntityId.HasValue &&
                                   notification.RelatedEntityType != null &&
                                   notification.RelatedEntityType.StartsWith("SystemAnnouncement"))
            .Select(notification => new
            {
                BroadcastId = notification.RelatedEntityId!.Value,
                notification.IsDeleted,
                notification.CreatedAt
            })
            .ToListAsync();
        var announcements = announcementRows
            .GroupBy(row => row.BroadcastId)
            .Select(group => new
            {
                IsArchived = group.All(row => row.IsDeleted),
                CreatedAt = group.Min(row => row.CreatedAt)
            })
            .ToList();

        var recentAuditActivities = await _db.AuditLogs
            .AsNoTracking()
            .Where(log => !log.IsDeleted)
            .OrderByDescending(log => log.CreatedAt)
            .Take(8)
            .Select(log => new DashboardRecentAuditActivityQueryDto
            {
                Action = log.Action,
                EntityType = log.EntityType,
                ActorName = log.User == null
                    ? null
                    : (log.User.FirstName + " " + log.User.LastName).Trim(),
                CreatedAt = log.CreatedAt
            })
            .ToListAsync();

        return new DashboardAdminGovernanceQueryDto
        {
            TotalUsers = await _db.Users.CountAsync(user => !user.IsDeleted),
            ActiveUsers = await _db.Users.CountAsync(user => !user.IsDeleted && user.Status == (int)UserStatus.Active),
            InactiveUsers = await _db.Users.CountAsync(user => !user.IsDeleted && user.Status == (int)UserStatus.Inactive),
            PendingUsers = await _db.Users.CountAsync(user => !user.IsDeleted && user.Status == (int)UserStatus.Pending),
            BannedUsers = await _db.Users.CountAsync(user => !user.IsDeleted && user.Status == (int)UserStatus.Banned),
            NewUsersLast7Days = await _db.Users.CountAsync(user => !user.IsDeleted && user.CreatedAt >= sevenDaysAgo),
            Families = await activeRoles.CountAsync(link => link.Role.Name == SystemRoles.Family),
            Caregivers = await activeRoles.CountAsync(link => link.Role.Name == SystemRoles.Caregiver),
            Admins = await activeRoles.CountAsync(link => link.Role.Name == SystemRoles.Admin),
            Managers = await activeRoles.CountAsync(link => link.Role.Name == SystemRoles.Manager),
            Moderators = await activeRoles.CountAsync(link => link.Role.Name == SystemRoles.Moderator),
            FinanceStaff = await activeRoles.CountAsync(link => link.Role.Name == SystemRoles.FinanceStaff),
            TotalSkills = await _db.Skills.CountAsync(skill => !skill.IsDeleted),
            ActiveSkills = await _db.Skills.CountAsync(skill => !skill.IsDeleted && skill.IsActive),
            InactiveSkills = await _db.Skills.CountAsync(skill => !skill.IsDeleted && !skill.IsActive),
            TotalContractTemplates = await _db.ContractTemplates.CountAsync(template => !template.IsDeleted),
            ActiveContractTemplates = await _db.ContractTemplates.CountAsync(template => !template.IsDeleted && template.IsActive),
            InactiveContractTemplates = await _db.ContractTemplates.CountAsync(template => !template.IsDeleted && !template.IsActive),
            ActiveAnnouncements = announcements.Count(announcement => !announcement.IsArchived),
            ArchivedAnnouncements = announcements.Count(announcement => announcement.IsArchived),
            AnnouncementsCreatedLast7Days = announcements.Count(announcement => announcement.CreatedAt >= sevenDaysAgo),
            AuditActivitiesLast24Hours = await _db.AuditLogs.CountAsync(log => !log.IsDeleted && log.CreatedAt >= oneDayAgo),
            AuditActivitiesLast7Days = await _db.AuditLogs.CountAsync(log => !log.IsDeleted && log.CreatedAt >= sevenDaysAgo),
            RecentAuditActivities = recentAuditActivities
        };
    }
}

