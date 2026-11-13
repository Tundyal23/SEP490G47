using CareNest_API.DTOs.Manager;

namespace CareNest_API.Repositories.Interfaces;

public interface IManagerBusinessReportRepository
{
    Task<ManagerBusinessReportData> GetUsersAsync(ManagerBusinessReportQuery query);
    Task<ManagerBusinessReportData> GetCareRequestsAsync(ManagerBusinessReportQuery query);
    Task<ManagerBusinessReportData> GetContractsAsync(ManagerBusinessReportQuery query);
    Task<ManagerBusinessReportData> GetModerationReportsAsync(ManagerBusinessReportQuery query);
    Task<ManagerBusinessReportData> GetSubscriptionsAsync(ManagerBusinessReportQuery query);
    Task<ManagerBusinessSummaryResponse> GetSummaryAsync(ManagerBusinessSummaryQuery query);
    Task SaveChangesAsync();
}
