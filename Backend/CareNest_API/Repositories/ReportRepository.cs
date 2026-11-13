using CareNest_API.Data;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;
    public class ReportRepository : IReportRepository
    {
    private readonly CareNestDbContext _db;

    public ReportRepository(CareNestDbContext db) => _db = db;

    public async Task<CareRequest?> GetCareRequestForReportAsync(Guid careRequestId) =>
        await _db.CareRequests
            .Where(j => j.Id == careRequestId && !j.IsDeleted)
            .Include(j => j.FamilyProfile)
            .FirstOrDefaultAsync();

    public async Task<Message?> GetMessageForReportAsync(Guid messageId) =>
        await _db.Messages.FirstOrDefaultAsync(m => m.Id == messageId && !m.IsDeleted);

    public async Task<User?> GetUserForProfileReportAsync(Guid userId) =>
        await _db.Users.FirstOrDefaultAsync(u => u.Id == userId && !u.IsDeleted);

    public async Task<Guid?> GetCareRequestOwnerUserIdAsync(Guid careRequestId) =>
        await _db.CareRequests
            .Where(j => j.Id == careRequestId)
            .Select(j => (Guid?)j.FamilyProfile!.UserId)
            .FirstOrDefaultAsync();

    public async Task<Guid?> GetMessageSenderUserIdAsync(Guid messageId) =>
        await _db.Messages
            .Where(m => m.Id == messageId)
            .Select(m => (Guid?)m.SenderUserId)
            .FirstOrDefaultAsync();

    public async Task<Message?> GetMessageDetailForModeratorAsync(Guid messageId) =>
        await _db.Messages
            .Where(m => m.Id == messageId)
            .Include(m => m.SenderUser)
            .Include(m => m.Conversation)
                .ThenInclude(c => c.ConversationParticipants)
                .ThenInclude(p => p.User)
            .FirstOrDefaultAsync();

    public async Task<CareRequest?> GetCareRequestDetailForModeratorAsync(Guid careRequestId) =>
        await _db.CareRequests
            .Where(j => j.Id == careRequestId)
            .Include(j => j.FamilyProfile)
                .ThenInclude(p => p.User)
            .FirstOrDefaultAsync();

    public async Task<User?> GetUserDetailForModeratorAsync(Guid userId) =>
        await _db.Users
            .Where(u => u.Id == userId)
            .FirstOrDefaultAsync();

    public async Task<bool> HasPendingReportAsync(Guid reporterUserId, Guid reportedEntityId, string reportedEntityType) =>
        await _db.Reports.AnyAsync(r =>
            !r.IsDeleted &&
            r.ReporterUserId == reporterUserId &&
            r.ReportedEntityId == reportedEntityId &&
            r.ReportedEntityType == reportedEntityType &&
            (r.Status == ReportWorkflowStatus.Pending || r.Status == ReportWorkflowStatus.Escalated));

    public async Task<int> CountReportsSinceAsync(Guid reporterUserId, DateTime sinceUtc) =>
        await _db.Reports.CountAsync(r =>
            !r.IsDeleted &&
            r.ReporterUserId == reporterUserId &&
            r.CreatedAt >= sinceUtc);

    public async Task<DateTime?> GetOldestReportCreatedAtSinceAsync(Guid reporterUserId, DateTime sinceUtc) =>
        await _db.Reports
            .Where(r =>
                !r.IsDeleted &&
                r.ReporterUserId == reporterUserId &&
                r.CreatedAt >= sinceUtc)
            .OrderBy(r => r.CreatedAt)
            .Select(r => (DateTime?)r.CreatedAt)
            .FirstOrDefaultAsync();

    public async Task<DateTime?> GetLatestCompletedReportMomentAsync(
        Guid reporterUserId,
        Guid reportedEntityId,
        string reportedEntityType) =>
        await _db.Reports
            .Where(r =>
                !r.IsDeleted &&
                r.ReporterUserId == reporterUserId &&
                r.ReportedEntityId == reportedEntityId &&
                r.ReportedEntityType == reportedEntityType &&
                (r.Status == ReportWorkflowStatus.ResolvedByModerator || r.Status == ReportWorkflowStatus.ClosedByManager))
            .Select(r => (DateTime?)(r.HandledAt ?? r.UpdatedAt ?? r.CreatedAt))
            .OrderByDescending(x => x)
            .FirstOrDefaultAsync();

    public async Task<(List<Report> Items, int TotalCount)> GetPagedReportsAsync(
        int? status,
        int? severity,
        string? entityType,
        string? search,
        int page,
        int pageSize)
    {
        var query = _db.Reports
            .Include(r => r.ReporterUser)
            .Include(r => r.HandledByNavigation)
            .Include(r => r.EscalatedByNavigation)
            .Include(r => r.ManagerDecidedByNavigation)
            .AsQueryable();

        if (status.HasValue)
            query = query.Where(r => r.Status == status.Value);

        if (severity.HasValue)
            query = query.Where(r => r.Severity == severity.Value);

        if (!string.IsNullOrWhiteSpace(entityType))
        {
            var type = entityType.Trim();
            query = query.Where(r => r.ReportedEntityType == type);
        }

        if (!string.IsNullOrWhiteSpace(search))
        {
            var s = search.Trim().ToLower();
            query = query.Where(r =>
                r.Reason.ToLower().Contains(s) ||
                r.ReportedEntityType.ToLower().Contains(s) ||
                r.ReporterUser.Email.ToLower().Contains(s) ||
                r.ReporterUser.FirstName.ToLower().Contains(s) ||
                r.ReporterUser.LastName.ToLower().Contains(s));
        }

        var totalCount = await query.CountAsync();

        var items = await query
            .OrderByDescending(r => r.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        return (items, totalCount);
    }

    public async Task<Report?> GetReportByIdAsync(Guid id, bool includeDeleted = false)
    {
        var query = _db.Reports
            .Include(r => r.ReporterUser)
            .Include(r => r.HandledByNavigation)
            .Include(r => r.EscalatedByNavigation)
            .Include(r => r.ManagerDecidedByNavigation)
            .AsQueryable();

        if (!includeDeleted)
            query = query.Where(r => !r.IsDeleted);

        return await query.FirstOrDefaultAsync(r => r.Id == id);
    }

    public void AddReport(Report report) => _db.Reports.Add(report);
    public async Task SaveChangesAsync() => await _db.SaveChangesAsync();

}

