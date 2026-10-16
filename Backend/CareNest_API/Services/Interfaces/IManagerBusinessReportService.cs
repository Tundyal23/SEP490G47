using CareNest_API.DTOs.Manager;

namespace CareNest_API.Services.Interfaces;

public interface IManagerBusinessReportService
{
    Task<ManagerBusinessSummaryResponse> GetSummaryAsync(ManagerBusinessSummaryQuery query);
    Task<ManagerBusinessReportFile> ExportAsync(
        Guid managerUserId,
        string reportType,
        ManagerBusinessReportQuery query);
}
