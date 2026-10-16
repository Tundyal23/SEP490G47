using CareNest_API.DTOs.Finance;

namespace CareNest_API.Services.Interfaces;

public interface IFinanceReportService
{
    Task<FinanceReportSummary> GetSummaryAsync(FinanceReportQuery query);
    Task<FinanceReportFile> ExportTransactionsAsync(Guid actorUserId, FinanceReportQuery query);
}
