using CareNest_API.DTOs.Finance;

namespace CareNest_API.Services.Interfaces;

public interface IFinanceReportService
{
    Task<FinanceReportSummary> GetSummaryAsync(FinanceReportQuery query);
    Task<FinanceDashboardData> GetDashboardAsync(FinanceReportQuery query);
    Task<FinanceTransactionPage> GetTransactionsAsync(FinanceTransactionQuery query);
    Task<FinanceReportFile> ExportTransactionsAsync(Guid actorUserId, FinanceReportQuery query);
}
