using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;
    public interface IReportRepository
    {
    Task<CareRequest?> GetCareRequestForReportAsync(Guid careRequestId);
    Task<Message?> GetMessageForReportAsync(Guid messageId);
    Task<User?> GetUserForProfileReportAsync(Guid userId);
    Task<Guid?> GetCareRequestOwnerUserIdAsync(Guid careRequestId);
    Task<Guid?> GetMessageSenderUserIdAsync(Guid messageId);
    Task<Message?> GetMessageDetailForModeratorAsync(Guid messageId);
    Task<CareRequest?> GetCareRequestDetailForModeratorAsync(Guid careRequestId);
    Task<User?> GetUserDetailForModeratorAsync(Guid userId);
    Task<bool> HasPendingReportAsync(Guid reporterUserId, Guid reportedEntityId, string reportedEntityType);
    Task<int> CountReportsSinceAsync(Guid reporterUserId, DateTime sinceUtc);
    Task<DateTime?> GetOldestReportCreatedAtSinceAsync(Guid reporterUserId, DateTime sinceUtc);
    Task<DateTime?> GetLatestCompletedReportMomentAsync(
        Guid reporterUserId,
        Guid reportedEntityId,
        string reportedEntityType);
    Task<(List<Report> Items, int TotalCount)> GetPagedReportsAsync(
        int? status,
        int? severity,
        string? entityType,
        string? search,
        int page,
        int pageSize);
    Task<Report?> GetReportByIdAsync(Guid id, bool includeDeleted = false);
    void AddReport(Report report);
    Task SaveChangesAsync();

}

