using CareNest_API.Data;
using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class ManagerCustomerSupportRepository : IManagerCustomerSupportRepository
{
    private readonly CareNestDbContext _db;

    public ManagerCustomerSupportRepository(CareNestDbContext db) => _db = db;

    public async Task<ManagerCustomerSupportOverviewResponse> GetOverviewAsync(DateTime overdueThresholdUtc)
    {
        var requests = BuildRequestQuery();

        return new ManagerCustomerSupportOverviewResponse
        {
            TotalRequests = await requests.CountAsync(),
            ReceivedRequests = await requests.CountAsync(request => request.Status == (int)CustomerSupportRequestStatus.Received),
            InProgressRequests = await requests.CountAsync(request => request.Status == (int)CustomerSupportRequestStatus.InProgress),
            ResolvedRequests = await requests.CountAsync(request => request.Status == (int)CustomerSupportRequestStatus.Resolved),
            ClosedRequests = await requests.CountAsync(request => request.Status == (int)CustomerSupportRequestStatus.Closed),
            UnassignedRequests = await requests.CountAsync(request => request.AssignedSupportUserId == null),
            OverdueOpenRequests = await requests.CountAsync(request =>
                request.Status <= (int)CustomerSupportRequestStatus.InProgress &&
                request.CreatedAt <= overdueThresholdUtc)
        };
    }

    public async Task<(List<CustomerSupportRequest> Items, int Total)> GetRequestsAsync(
        ManagerCustomerSupportListQuery query,
        DateTime overdueThresholdUtc)
    {
        var requests = BuildRequestQuery();

        if (query.AssignedSupportUserId.HasValue)
            requests = requests.Where(request => request.AssignedSupportUserId == query.AssignedSupportUserId.Value);
        if (query.RequesterUserId.HasValue)
            requests = requests.Where(request => request.RequesterUserId == query.RequesterUserId.Value);
        if (query.CreatedFrom.HasValue)
        {
            var fromUtc = query.CreatedFrom.Value.ToDateTime(TimeOnly.MinValue, DateTimeKind.Utc);
            requests = requests.Where(request => request.CreatedAt >= fromUtc);
        }
        if (query.CreatedTo.HasValue)
        {
            var toExclusiveUtc = query.CreatedTo.Value.AddDays(1).ToDateTime(TimeOnly.MinValue, DateTimeKind.Utc);
            requests = requests.Where(request => request.CreatedAt < toExclusiveUtc);
        }
        if (query.StatusValue.HasValue)
            requests = requests.Where(request => request.Status == query.StatusValue.Value);

        if (!string.IsNullOrWhiteSpace(query.Search))
        {
            var search = query.Search.Trim();
            requests = requests.Where(request =>
                request.Subject.Contains(search) ||
                request.Category.Contains(search) ||
                request.RequesterUser.Email.Contains(search) ||
                (request.RequesterUser.FirstName + " " + request.RequesterUser.LastName).Contains(search) ||
                (request.AssignedSupportUser != null &&
                 (request.AssignedSupportUser.Email.Contains(search) ||
                  (request.AssignedSupportUser.FirstName + " " + request.AssignedSupportUser.LastName).Contains(search))));
        }

        var total = await requests.CountAsync();
        var items = await IncludeUsers(requests)
            .OrderByDescending(request => request.CreatedAt)
            .ThenBy(request => request.Id)
            .Skip((query.Page - 1) * query.PageSize)
            .Take(query.PageSize)
            .ToListAsync();

        return (items, total);
    }

    public Task<CustomerSupportRequest?> GetRequestByIdAsync(Guid requestId) =>
        IncludeRequestDetail(BuildRequestQuery().Where(request => request.Id == requestId))
            .AsSplitQuery()
            .FirstOrDefaultAsync();

    public async Task<IReadOnlyList<ManagerCustomerSupportStaffPerformanceResponse>> GetStaffPerformanceAsync(
        DateTime overdueThresholdUtc)
    {
        return await BuildRequestQuery()
            .Where(request => request.AssignedSupportUserId != null)
            .GroupBy(request => new
            {
                request.AssignedSupportUser!.Id,
                request.AssignedSupportUser.FirstName,
                request.AssignedSupportUser.LastName,
                request.AssignedSupportUser.Email,
                request.AssignedSupportUser.PhoneNumber
            })
            .Select(group => new ManagerCustomerSupportStaffPerformanceResponse
            {
                Staff = new ManagerCustomerSupportUserResponse
                {
                    Id = group.Key.Id,
                    FullName = group.Key.FirstName + " " + group.Key.LastName,
                    Email = group.Key.Email,
                    PhoneNumber = group.Key.PhoneNumber
                },
                TotalAssignedRequests = group.Count(),
                OpenRequests = group.Count(request => request.Status <= (int)CustomerSupportRequestStatus.InProgress),
                CompletedRequests = group.Count(request => request.Status >= (int)CustomerSupportRequestStatus.Resolved),
                OverdueOpenRequests = group.Count(request =>
                    request.Status <= (int)CustomerSupportRequestStatus.InProgress &&
                    request.CreatedAt <= overdueThresholdUtc),
                AverageResolutionHours = group
                    .Where(request => request.ResolvedAt != null || request.ClosedAt != null)
                    .Average(request => (double?)EF.Functions.DateDiffMinute(
                        request.CreatedAt,
                        request.ResolvedAt ?? request.ClosedAt!.Value)) / 60d
            })
            .OrderByDescending(item => item.TotalAssignedRequests)
            .ThenBy(item => item.Staff.FullName)
            .ToListAsync();
    }

    private IQueryable<CustomerSupportRequest> BuildRequestQuery() =>
        _db.CustomerSupportRequests.AsNoTracking().Where(request => !request.IsDeleted);

    private static IQueryable<CustomerSupportRequest> IncludeUsers(IQueryable<CustomerSupportRequest> requests) =>
        requests
            .Include(request => request.RequesterUser)
            .Include(request => request.AssignedSupportUser);

    private static IQueryable<CustomerSupportRequest> IncludeRequestDetail(IQueryable<CustomerSupportRequest> requests) =>
        IncludeUsers(requests)
            .Include(request => request.CustomerSupportRequestNotes.Where(note => !note.IsDeleted))
                .ThenInclude(note => note.AuthorUser);
}
