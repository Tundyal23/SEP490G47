using CareNest_API.DTOs.Report;
using System.ComponentModel.DataAnnotations;
using System.Threading.Tasks;
namespace CareNest_API.Services.Interfaces;
    public interface IReportService
    {
    Task<Guid> ReportCareRequestAsync(Guid careRequestId, Guid reporterUserId, CreateReportRequest request);
    Task<Guid> ReportProfileAsync(Guid profileUserId, Guid reporterUserId, CreateReportRequest request);
    Task<Guid> ReportCareRequestWithMediaAsync(Guid careRequestId, Guid reporterUserId, CreateReportWithMediaRequest request, CancellationToken cancellationToken);
    Task<Guid> ReportProfileWithMediaAsync(Guid profileUserId, Guid reporterUserId, CreateReportWithMediaRequest request, CancellationToken cancellationToken);
    Task<ReportListResponse> GetModeratorReportsAsync(
        int? status,
        string? entityType,
        string? search,
        int page,
        int pageSize);
    Task<(bool Success, ReportDetailDto? Data, string? Message)> GetModeratorReportDetailAsync(Guid id);
    Task<(bool Success, int StatusCode, string Message)> ResolveReportAsync(
        Guid id,
        Guid moderatorUserId,
        ResolveReportRequest request);
    Task<(bool Success, int StatusCode, string Message)> ToggleReportStatusAsync(
        Guid id,
        Guid moderatorUserId,
        bool isActive);
    Task<(bool Success, int StatusCode, string Message)> EscalateReportAsync(
        Guid id, Guid moderatorUserId, EscalateReportRequest request);
    Task<(bool Success, int StatusCode, string Message, ManagerReportDecisionResponse? Data)> DecideReportAsync(
        Guid id, Guid managerUserId, ManagerReportDecisionRequest request);
}

