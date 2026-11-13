using CareNest_API.DTOs.Finance;

namespace CareNest_API.Repositories.Interfaces;

public interface IFinanceReportRepository
{
    Task<FinanceReportSummary> GetSummaryAsync(FinanceReportQuery query);
    Task<FinanceDashboardData> GetDashboardAsync(FinanceReportQuery query);
    Task<FinanceTransactionPage> GetTransactionsAsync(FinanceTransactionQuery query);
    Task<FinanceReportData> GetTransactionReportAsync(FinanceReportQuery query);
    Task SaveChangesAsync();
}
