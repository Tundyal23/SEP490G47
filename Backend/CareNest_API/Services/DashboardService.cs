using CareNest_API.DTOs.Dashboard;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;
    public class DashboardService : IDashboardService
    {
    private readonly IDashboardRepository _dashboardRepo;
    public DashboardService(IDashboardRepository dashboardRepo)
    {
        _dashboardRepo = dashboardRepo;
    }
    public async Task<AdminDashboardStatsDto> GetAdminDashboardStatsAsync()
    {
        var overview = await _dashboardRepo.GetAdminGovernanceDashboardAsync(DateTime.UtcNow);

        return new AdminDashboardStatsDto
        {
            AccountOverview = new AdminAccountOverviewDto
            {
                TotalUsers = overview.TotalUsers,
                ActiveUsers = overview.ActiveUsers,
                InactiveUsers = overview.InactiveUsers,
                PendingUsers = overview.PendingUsers,
                BannedUsers = overview.BannedUsers,
                NewUsersLast7Days = overview.NewUsersLast7Days,
                Families = overview.Families,
                Caregivers = overview.Caregivers,
                Admins = overview.Admins,
                Managers = overview.Managers,
                Moderators = overview.Moderators,
                FinanceStaff = overview.FinanceStaff
            },
            MasterDataOverview = new AdminMasterDataOverviewDto
            {
                TotalSkills = overview.TotalSkills,
                ActiveSkills = overview.ActiveSkills,
                InactiveSkills = overview.InactiveSkills,
                TotalContractTemplates = overview.TotalContractTemplates,
                ActiveContractTemplates = overview.ActiveContractTemplates,
                InactiveContractTemplates = overview.InactiveContractTemplates
            },
            AnnouncementOverview = new AdminAnnouncementOverviewDto
            {
                ActiveAnnouncements = overview.ActiveAnnouncements,
                ArchivedAnnouncements = overview.ArchivedAnnouncements,
                CreatedLast7Days = overview.AnnouncementsCreatedLast7Days
            },
            AuditOverview = new AdminAuditOverviewDto
            {
                ActivitiesLast24Hours = overview.AuditActivitiesLast24Hours,
                ActivitiesLast7Days = overview.AuditActivitiesLast7Days,
                RecentActivities = overview.RecentAuditActivities.Select(activity => new AdminRecentAuditActivityDto
                {
                    Action = activity.Action,
                    EntityType = activity.EntityType,
                    ActorName = activity.ActorName,
                    CreatedAt = activity.CreatedAt
                }).ToList()
            }
        };
    }

    public async Task<ModeratorDashboardStatsDto> GetModeratorDashboardStatsAsync()
    {
        var userStats = await GetUserStatsAsync();
        var (pendingVerifications, pendingCareRequests, pendingReports, activeCares, totalContracts) =
            await GetCurrentModerationHealthCountersAsync();

        return new ModeratorDashboardStatsDto
        {
            UserStats = userStats,
            PlatformHealth = new PlatformHealthStatsDto
            {
                PendingVerifications = pendingVerifications,
                ActiveCareRequest = activeCares,
                TotalContracts = totalContracts
            },
            ModerationQueue = await GetModerationQueueStatsAsync(pendingVerifications, pendingCareRequests, pendingReports),
            ModerationResults = await GetModerationResultsAsync(),
            UserGrowth = await GetUserGrowthStatsAsync()
        };
    }

    public async Task<ManagerDashboardStatsDto> GetManagerDashboardStatsAsync()
    {
        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var careOperations = await _dashboardRepo.GetManagerCareOperationsAsync(today);
        var contractOverview = await _dashboardRepo.GetManagerContractOverviewAsync(today);
        var activityOverview = await _dashboardRepo.GetManagerActivityOverviewAsync(DateTime.UtcNow);

        return new ManagerDashboardStatsDto
        {
            CareOperations = new ManagerCareOperationsStatsDto
            {
                TotalCareRequests = careOperations.TotalCareRequests,
                PendingModerationCareRequests = careOperations.PendingModerationCareRequests,
                PublicCareRequests = careOperations.PublicCareRequests,
                HiddenCareRequests = careOperations.HiddenCareRequests,
                ExpiredCareRequests = careOperations.ExpiredCareRequests,
                RejectedCareRequests = careOperations.RejectedCareRequests,
                TotalApplications = careOperations.TotalApplications,
                PendingApplications = careOperations.PendingApplications,
                ApprovedApplications = careOperations.ApprovedApplications,
                RejectedApplications = careOperations.RejectedApplications,
                WithdrawnApplications = careOperations.WithdrawnApplications,
                TotalBookings = careOperations.TotalBookings,
                ConfirmedBookings = careOperations.ConfirmedBookings,
                UpcomingBookings = careOperations.UpcomingBookings,
                ActiveBookings = careOperations.ActiveBookings
            },
            ContractOverview = new ManagerContractOverviewDto
            {
                TotalContracts = contractOverview.TotalContracts,
                FullySignedContracts = contractOverview.FullySignedContracts,
                PendingSignatureContracts = contractOverview.PendingSignatureContracts,
                ActiveContracts = contractOverview.ActiveContracts,
                CompletedContracts = contractOverview.CompletedContracts
            },
            SeriousReportOverview = new ManagerSeriousReportOverviewDto
            {
                PendingManagerDecisions = await _dashboardRepo.GetEscalatedReportsCountAsync()
            },
            ActivityOverview = new ManagerActivityOverviewDto
            {
                ActivitiesLast24Hours = activityOverview.ActivitiesLast24Hours,
                ActivitiesLast7Days = activityOverview.ActivitiesLast7Days,
                RecentActivities = activityOverview.RecentActivities.Select(activity => new ManagerRecentActivityDto
                {
                    Action = activity.Action,
                    EntityType = activity.EntityType,
                    ActorName = activity.ActorName,
                    CreatedAt = activity.CreatedAt
                }).ToList()
            }
        };
    }

    private async Task<(int PendingVerifications, int PendingCareRequests, int PendingReports, int ActiveCares, int TotalContracts)> GetCurrentModerationHealthCountersAsync()
    {
        var pendingVerifications = await _dashboardRepo.GetPendingVerificationCountAsync();
        var activeCares = await _dashboardRepo.GetActiveCareRequestCountAsync();
        var totalContracts = await _dashboardRepo.GetTotalContractsCountAsync();
        var pendingCareRequests = await _dashboardRepo.GetPendingCareRequestCountAsync();
        var pendingReports = await _dashboardRepo.GetPendingReportsCountAsync();

        return (pendingVerifications, pendingCareRequests, pendingReports, activeCares, totalContracts);
    }

    private async Task<UserStatsDto> GetUserStatsAsync()
    {
        var totalUsers = await _dashboardRepo.GetTotalUsersCountAsync();
        var totalFamilies = await _dashboardRepo.GetUserCountByRoleAsync("Family");
        var totalCaregivers = await _dashboardRepo.GetUserCountByRoleAsync("Caregiver");
        var totalModerators = await _dashboardRepo.GetUserCountByRoleAsync("Moderator");
        var activeUsers = await _dashboardRepo.GetUserCountByStatusAsync((int)UserStatus.Active);
        var inactiveUsers = await _dashboardRepo.GetUserCountByStatusAsync((int)UserStatus.Inactive);
        var pendingUsers = await _dashboardRepo.GetUserCountByStatusAsync((int)UserStatus.Pending);
        var bannedUsers = await _dashboardRepo.GetUserCountByStatusAsync((int)UserStatus.Banned);

        return new UserStatsDto
        {
            TotalUsers = totalUsers,
            TotalFamilies = totalFamilies,
            TotalCaregivers = totalCaregivers,
            TotalModerators = totalModerators,
            ActiveUsers = activeUsers,
            InactiveUsers = inactiveUsers,
            PendingUsers = pendingUsers,
            BannedUsers = bannedUsers
        };
    }

    private async Task<RevenueStatsDto> GetRevenueStatsAsync()
    {
        var todayUtc = DateTime.UtcNow.Date;
        var start7Days = todayUtc.AddDays(-6);
        var start30Days = todayUtc.AddDays(-29);
        var start12Months = new DateTime(todayUtc.Year, todayUtc.Month, 1).AddMonths(-11);
        var endMonth = new DateTime(todayUtc.Year, todayUtc.Month, 1);

        var totalRevenue = await _dashboardRepo.GetTotalRevenueAsync();
        var recentTransactions = await _dashboardRepo.GetRecentTransactionsAsync(5);
        var monthlyRevenue = await _dashboardRepo.GetMonthlyRevenueAsync(12);
        var completedTransactions = await _dashboardRepo.GetCompletedTransactionEventsSinceAsync(start12Months);

        return new RevenueStatsDto
        {
            TotalRevenue = totalRevenue,
            MonthlyRevenue = monthlyRevenue.Select(m => new MonthlyRevenueDto
            {
                Year = m.Year,
                Month = m.Month,
                Revenue = m.Revenue
            }).ToList(),
            Last7Days = BuildRevenueDailySeries(start7Days, todayUtc, completedTransactions),
            Last30Days = BuildRevenueDailySeries(start30Days, todayUtc, completedTransactions),
            Last12Months = BuildRevenueMonthlySeries(start12Months, endMonth, completedTransactions),
            RecentTransactions = recentTransactions.Select(t => new RecentTransactionDto
            {
                Id = t.Id,
                Amount = t.Amount,
                Status = t.Status,
                Type = t.Type,
                Description = t.Description,
                CreatedAt = t.CreatedAt,
                UserName = t.UserName?.Trim(),
                UserEmail = t.UserEmail
            }).ToList()
        };
    }

    private async Task<SubscriptionStatsDto> GetSubscriptionStatsAsync()
    {
        var todayUtc = DateTime.UtcNow.Date;
        var start7Days = todayUtc.AddDays(-6);
        var start30Days = todayUtc.AddDays(-29);
        var start12Months = new DateTime(todayUtc.Year, todayUtc.Month, 1).AddMonths(-11);
        var endMonth = new DateTime(todayUtc.Year, todayUtc.Month, 1);

        var total = await _dashboardRepo.GetTotalSubscriptionsAsync();
        var active = await _dashboardRepo.GetActiveSubscriptionsAsync();
        var expired = await _dashboardRepo.GetExpiredSubscriptionsAsync();
        var monthlySubscriptions = await _dashboardRepo.GetMonthlySubscriptionsAsync(12);
        var createdSubscriptions = await _dashboardRepo.GetCreatedSubscriptionDatesSinceAsync(start12Months);

        return new SubscriptionStatsDto
        {
            TotalSubscriptions = total,
            ActiveSubs = active,
            ExpiredSubs = expired,
            MonthlySubs = monthlySubscriptions.Select(m => new MonthlySubscriptionDto
            {
                Year = m.Year,
                Month = m.Month,
                Count = m.Count
            }).ToList(),
            Last7Days = BuildSubscriptionDailySeries(start7Days, todayUtc, createdSubscriptions),
            Last30Days = BuildSubscriptionDailySeries(start30Days, todayUtc, createdSubscriptions),
            Last12Months = BuildSubscriptionMonthlySeries(start12Months, endMonth, createdSubscriptions)
        };
    }

    private async Task<ModerationQueueStatsDto> GetModerationQueueStatsAsync(
        int currentPendingVerifications,
        int currentPendingCareRequests,
        int currentPendingReports)
    {
        var todayUtc = DateTime.UtcNow.Date;
        var start7Days = todayUtc.AddDays(-6);
        var start30Days = todayUtc.AddDays(-29);
        var start12Months = new DateTime(todayUtc.Year, todayUtc.Month, 1).AddMonths(-11);

        return new ModerationQueueStatsDto
        {
            PendingVerifications = currentPendingVerifications,
            PendingCareRequests = currentPendingCareRequests,
            PendingReports = currentPendingReports,
            Last7Days = await GetQueueRangeStatsAsync(start7Days),
            Last30Days = await GetQueueRangeStatsAsync(start30Days),
            Last12Months = await GetQueueRangeStatsAsync(start12Months)
        };
    }

    private async Task<QueueRangeStatsDto> GetQueueRangeStatsAsync(DateTime startDateUtc)
    {
        var todayUtc = DateTime.UtcNow.Date;
        var startDate = startDateUtc.Date;
        var useMonthlyBuckets = startDate.Day == 1 && startDate.Month != todayUtc.Month || (todayUtc - startDate).TotalDays > 31;

        var pendingVerificationDates = await _dashboardRepo.GetPendingVerificationDatesSinceAsync(startDateUtc);
        var pendingCareRequestDates = await _dashboardRepo.GetPendingCareRequestDatesSinceAsync(startDateUtc);
        var pendingReportDates = await _dashboardRepo.GetPendingReportDatesSinceAsync(startDateUtc);

        return new QueueRangeStatsDto
        {
            PendingVerifications = pendingVerificationDates.Count,
            PendingCareRequests = pendingCareRequestDates.Count,
            PendingReports = pendingReportDates.Count,
            Timeline = useMonthlyBuckets
                ? BuildQueueMonthlySeries(
                    new DateTime(startDate.Year, startDate.Month, 1),
                    new DateTime(todayUtc.Year, todayUtc.Month, 1),
                    pendingVerificationDates,
                    pendingCareRequestDates,
                    pendingReportDates)
                : BuildQueueDailySeries(
                    startDate,
                    todayUtc,
                    pendingVerificationDates,
                    pendingCareRequestDates,
                    pendingReportDates)
        };
    }

    private async Task<ModerationResultsStatsDto> GetModerationResultsAsync()
    {
        var todayUtc = DateTime.UtcNow.Date;
        var start7Days = todayUtc.AddDays(-6);
        var start30Days = todayUtc.AddDays(-29);
        var start12Months = new DateTime(todayUtc.Year, todayUtc.Month, 1).AddMonths(-11);
        var endMonth = new DateTime(todayUtc.Year, todayUtc.Month, 1);

        var verificationItems = await _dashboardRepo.GetVerificationModerationEventsSinceAsync(start12Months);
        var careItems = await _dashboardRepo.GetCareRequestModerationEventsSinceAsync(start12Months);

        return new ModerationResultsStatsDto
        {
            Last7Days = BuildModerationDailySeries(start7Days, todayUtc, verificationItems, careItems),
            Last30Days = BuildModerationDailySeries(start30Days, todayUtc, verificationItems, careItems),
            Last12Months = BuildModerationMonthlySeries(start12Months, endMonth, verificationItems, careItems)
        };
    }

    private async Task<UserGrowthStatsDto> GetUserGrowthStatsAsync()
    {
        var todayUtc = DateTime.UtcNow.Date;
        var start7Days = todayUtc.AddDays(-6);
        var start30Days = todayUtc.AddDays(-29);
        var start12Months = new DateTime(todayUtc.Year, todayUtc.Month, 1).AddMonths(-11);
        var endMonth = new DateTime(todayUtc.Year, todayUtc.Month, 1);

        var createdAtList = await _dashboardRepo.GetUserCreatedDatesSinceAsync(start12Months);

        return new UserGrowthStatsDto
        {
            Last7Days = BuildUserGrowthDailySeries(start7Days, todayUtc, createdAtList),
            Last30Days = BuildUserGrowthDailySeries(start30Days, todayUtc, createdAtList),
            Last12Months = BuildUserGrowthMonthlySeries(start12Months, endMonth, createdAtList)
        };
    }

    private static List<DailyModerationResultDto> BuildModerationDailySeries(
        DateTime startDate,
        DateTime endDate,
        IEnumerable<DashboardModerationEventQueryDto> verificationItems,
        IEnumerable<DashboardModerationEventQueryDto> careItems)
    {
        var verificationApproved = verificationItems
            .Where(v => v.Status == (int)CaregiverVerificationRequestStatus.Approved)
            .GroupBy(v => v.Date.Date)
            .ToDictionary(group => group.Key, group => group.Count());
        var verificationRejected = verificationItems
            .Where(v => v.Status == (int)CaregiverVerificationRequestStatus.Rejected)
            .GroupBy(v => v.Date.Date)
            .ToDictionary(group => group.Key, group => group.Count());
        var careApproved = careItems
            .Where(j => j.Status == (int)CareRequestModerationStatus.Approved)
            .GroupBy(j => j.Date.Date)
            .ToDictionary(group => group.Key, group => group.Count());
        var careRejected = careItems
            .Where(j => j.Status == (int)CareRequestModerationStatus.Rejected)
            .GroupBy(j => j.Date.Date)
            .ToDictionary(group => group.Key, group => group.Count());

        var items = new List<DailyModerationResultDto>();
        for (var date = startDate; date <= endDate; date = date.AddDays(1))
        {
            verificationApproved.TryGetValue(date, out var verificationApprovedCount);
            verificationRejected.TryGetValue(date, out var verificationRejectedCount);
            careApproved.TryGetValue(date, out var careApprovedCount);
            careRejected.TryGetValue(date, out var careRejectedCount);

            items.Add(new DailyModerationResultDto
            {
                Date = date,
                Label = date.ToString("dd/MM"),
                VerificationApproved = verificationApprovedCount,
                VerificationRejected = verificationRejectedCount,
                CareApproved = careApprovedCount,
                CareRejected = careRejectedCount
            });
        }

        return items;
    }

    private static List<DailyModerationResultDto> BuildModerationMonthlySeries(
        DateTime startMonth,
        DateTime endMonth,
        IEnumerable<DashboardModerationEventQueryDto> verificationItems,
        IEnumerable<DashboardModerationEventQueryDto> careItems)
    {
        var verificationApproved = verificationItems
            .Where(v => v.Status == (int)CaregiverVerificationRequestStatus.Approved)
            .GroupBy(v => new DateTime(v.Date.Year, v.Date.Month, 1))
            .ToDictionary(group => group.Key, group => group.Count());
        var verificationRejected = verificationItems
            .Where(v => v.Status == (int)CaregiverVerificationRequestStatus.Rejected)
            .GroupBy(v => new DateTime(v.Date.Year, v.Date.Month, 1))
            .ToDictionary(group => group.Key, group => group.Count());
        var careApproved = careItems
            .Where(j => j.Status == (int)CareRequestModerationStatus.Approved)
            .GroupBy(j => new DateTime(j.Date.Year, j.Date.Month, 1))
            .ToDictionary(group => group.Key, group => group.Count());
        var careRejected = careItems
            .Where(j => j.Status == (int)CareRequestModerationStatus.Rejected)
            .GroupBy(j => new DateTime(j.Date.Year, j.Date.Month, 1))
            .ToDictionary(group => group.Key, group => group.Count());

        var items = new List<DailyModerationResultDto>();
        for (var month = startMonth; month <= endMonth; month = month.AddMonths(1))
        {
            verificationApproved.TryGetValue(month, out var verificationApprovedCount);
            verificationRejected.TryGetValue(month, out var verificationRejectedCount);
            careApproved.TryGetValue(month, out var careApprovedCount);
            careRejected.TryGetValue(month, out var careRejectedCount);

            items.Add(new DailyModerationResultDto
            {
                Date = month,
                Label = month.ToString("MM/yyyy"),
                VerificationApproved = verificationApprovedCount,
                VerificationRejected = verificationRejectedCount,
                CareApproved = careApprovedCount,
                CareRejected = careRejectedCount
            });
        }

        return items;
    }

    private static List<DailyUserGrowthDto> BuildUserGrowthDailySeries(
        DateTime startDate,
        DateTime endDate,
        IEnumerable<DateTime> createdAtList)
    {
        var countsByDate = createdAtList
            .GroupBy(createdAt => createdAt.Date)
            .ToDictionary(group => group.Key, group => group.Count());

        var items = new List<DailyUserGrowthDto>();
        for (var date = startDate; date <= endDate; date = date.AddDays(1))
        {
            countsByDate.TryGetValue(date, out var count);
            items.Add(new DailyUserGrowthDto
            {
                Date = date,
                Label = date.ToString("dd/MM"),
                NewUsers = count
            });
        }

        return items;
    }

    private static List<DailyUserGrowthDto> BuildUserGrowthMonthlySeries(
        DateTime startMonth,
        DateTime endMonth,
        IEnumerable<DateTime> createdAtList)
    {
        var countsByMonth = createdAtList
            .GroupBy(createdAt => new DateTime(createdAt.Year, createdAt.Month, 1))
            .ToDictionary(group => group.Key, group => group.Count());

        var items = new List<DailyUserGrowthDto>();
        for (var month = startMonth; month <= endMonth; month = month.AddMonths(1))
        {
            countsByMonth.TryGetValue(month, out var count);
            items.Add(new DailyUserGrowthDto
            {
                Date = month,
                Label = month.ToString("MM/yyyy"),
                NewUsers = count
            });
        }

        return items;
    }

    private static List<QueueTimelinePointDto> BuildQueueDailySeries(
        DateTime startDate,
        DateTime endDate,
        IEnumerable<DateTime> verificationDates,
        IEnumerable<DateTime> careRequestDates,
        IEnumerable<DateTime> reportDates)
    {
        var verificationsByDate = verificationDates
            .GroupBy(date => date.Date)
            .ToDictionary(group => group.Key, group => group.Count());
        var careRequestsByDate = careRequestDates
            .GroupBy(date => date.Date)
            .ToDictionary(group => group.Key, group => group.Count());
        var reportsByDate = reportDates
            .GroupBy(date => date.Date)
            .ToDictionary(group => group.Key, group => group.Count());

        var items = new List<QueueTimelinePointDto>();
        for (var date = startDate; date <= endDate; date = date.AddDays(1))
        {
            verificationsByDate.TryGetValue(date, out var verificationCount);
            careRequestsByDate.TryGetValue(date, out var careRequestCount);
            reportsByDate.TryGetValue(date, out var reportCount);

            items.Add(new QueueTimelinePointDto
            {
                Date = date,
                Label = date.ToString("dd/MM"),
                PendingVerifications = verificationCount,
                PendingCareRequests = careRequestCount,
                PendingReports = reportCount
            });
        }

        return items;
    }

    private static List<QueueTimelinePointDto> BuildQueueMonthlySeries(
        DateTime startMonth,
        DateTime endMonth,
        IEnumerable<DateTime> verificationDates,
        IEnumerable<DateTime> careRequestDates,
        IEnumerable<DateTime> reportDates)
    {
        var verificationsByMonth = verificationDates
            .GroupBy(date => new DateTime(date.Year, date.Month, 1))
            .ToDictionary(group => group.Key, group => group.Count());
        var careRequestsByMonth = careRequestDates
            .GroupBy(date => new DateTime(date.Year, date.Month, 1))
            .ToDictionary(group => group.Key, group => group.Count());
        var reportsByMonth = reportDates
            .GroupBy(date => new DateTime(date.Year, date.Month, 1))
            .ToDictionary(group => group.Key, group => group.Count());

        var items = new List<QueueTimelinePointDto>();
        for (var month = startMonth; month <= endMonth; month = month.AddMonths(1))
        {
            verificationsByMonth.TryGetValue(month, out var verificationCount);
            careRequestsByMonth.TryGetValue(month, out var careRequestCount);
            reportsByMonth.TryGetValue(month, out var reportCount);

            items.Add(new QueueTimelinePointDto
            {
                Date = month,
                Label = month.ToString("MM/yyyy"),
                PendingVerifications = verificationCount,
                PendingCareRequests = careRequestCount,
                PendingReports = reportCount
            });
        }

        return items;
    }

    private static List<RevenuePointDto> BuildRevenueDailySeries(
        DateTime startDate,
        DateTime endDate,
        IEnumerable<DashboardRevenueEventQueryDto> events)
    {
        var revenueByDate = events
            .GroupBy(item => item.Date.Date)
            .ToDictionary(group => group.Key, group => group.Sum(x => x.Revenue));

        var items = new List<RevenuePointDto>();
        for (var date = startDate; date <= endDate; date = date.AddDays(1))
        {
            revenueByDate.TryGetValue(date, out var revenue);
            items.Add(new RevenuePointDto
            {
                Date = date,
                Label = date.ToString("dd/MM"),
                Revenue = revenue
            });
        }

        return items;
    }

    private static List<RevenuePointDto> BuildRevenueMonthlySeries(
        DateTime startMonth,
        DateTime endMonth,
        IEnumerable<DashboardRevenueEventQueryDto> events)
    {
        var revenueByMonth = events
            .GroupBy(item => new DateTime(item.Date.Year, item.Date.Month, 1))
            .ToDictionary(group => group.Key, group => group.Sum(x => x.Revenue));

        var items = new List<RevenuePointDto>();
        for (var month = startMonth; month <= endMonth; month = month.AddMonths(1))
        {
            revenueByMonth.TryGetValue(month, out var revenue);
            items.Add(new RevenuePointDto
            {
                Date = month,
                Label = month.ToString("MM/yyyy"),
                Revenue = revenue
            });
        }

        return items;
    }

    private static List<SubscriptionPointDto> BuildSubscriptionDailySeries(
        DateTime startDate,
        DateTime endDate,
        IEnumerable<DateTime> createdAtList)
    {
        var countsByDate = createdAtList
            .GroupBy(createdAt => createdAt.Date)
            .ToDictionary(group => group.Key, group => group.Count());

        var items = new List<SubscriptionPointDto>();
        for (var date = startDate; date <= endDate; date = date.AddDays(1))
        {
            countsByDate.TryGetValue(date, out var count);
            items.Add(new SubscriptionPointDto
            {
                Date = date,
                Label = date.ToString("dd/MM"),
                Count = count
            });
        }

        return items;
    }

    private static List<SubscriptionPointDto> BuildSubscriptionMonthlySeries(
        DateTime startMonth,
        DateTime endMonth,
        IEnumerable<DateTime> createdAtList)
    {
        var countsByMonth = createdAtList
            .GroupBy(createdAt => new DateTime(createdAt.Year, createdAt.Month, 1))
            .ToDictionary(group => group.Key, group => group.Count());

        var items = new List<SubscriptionPointDto>();
        for (var month = startMonth; month <= endMonth; month = month.AddMonths(1))
        {
            countsByMonth.TryGetValue(month, out var count);
            items.Add(new SubscriptionPointDto
            {
                Date = month,
                Label = month.ToString("MM/yyyy"),
                Count = count
            });
        }

        return items;
    }
}

