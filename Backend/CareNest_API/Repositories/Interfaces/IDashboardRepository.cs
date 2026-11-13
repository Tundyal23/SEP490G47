using CareNest_API.DTOs.Dashboard;

namespace CareNest_API.Repositories.Interfaces;
    public interface IDashboardRepository
    {
    Task<int> GetTotalUsersCountAsync();
    Task<int> GetUserCountByRoleAsync(string roleName);
    Task<int> GetUserCountByStatusAsync(int status);
    Task<int> GetPendingVerificationCountAsync();
    Task<int> GetActiveCareRequestCountAsync();
    Task<int> GetTotalContractsCountAsync();
    Task<int> GetPendingCareRequestCountAsync();
    Task<int> GetPendingReportsCountAsync();
    Task<List<DateTime>> GetPendingVerificationDatesSinceAsync(DateTime startDateUtc);
    Task<List<DateTime>> GetPendingCareRequestDatesSinceAsync(DateTime startDateUtc);
    Task<List<DateTime>> GetPendingReportDatesSinceAsync(DateTime startDateUtc);
    Task<List<DashboardModerationEventQueryDto>> GetVerificationModerationEventsSinceAsync(DateTime startDateUtc);
    Task<List<DashboardModerationEventQueryDto>> GetCareRequestModerationEventsSinceAsync(DateTime startDateUtc);
    Task<List<DateTime>> GetUserCreatedDatesSinceAsync(DateTime startDateUtc);
    Task<decimal> GetTotalRevenueAsync();
    Task<List<DashboardMonthlyRevenueQueryDto>> GetMonthlyRevenueAsync(int months = 12);
    Task<List<DashboardRecentTransactionQueryDto>> GetRecentTransactionsAsync(int count = 5);
    Task<List<DashboardRevenueEventQueryDto>> GetCompletedTransactionEventsSinceAsync(DateTime startDateUtc);
    Task<int> GetTotalSubscriptionsAsync();
    Task<int> GetActiveSubscriptionsAsync();
    Task<int> GetExpiredSubscriptionsAsync();
    Task<List<DashboardMonthlySubscriptionQueryDto>> GetMonthlySubscriptionsAsync(int months = 12);
    Task<List<DateTime>> GetCreatedSubscriptionDatesSinceAsync(DateTime startDateUtc);
    Task<DashboardManagerCareOperationsQueryDto> GetManagerCareOperationsAsync(DateOnly currentDate);
    Task<DashboardManagerContractOverviewQueryDto> GetManagerContractOverviewAsync(DateOnly currentDate);
    Task<int> GetEscalatedReportsCountAsync();
    Task<DashboardManagerActivityOverviewQueryDto> GetManagerActivityOverviewAsync(DateTime nowUtc);
    Task<DashboardAdminGovernanceQueryDto> GetAdminGovernanceDashboardAsync(DateTime nowUtc);

}

