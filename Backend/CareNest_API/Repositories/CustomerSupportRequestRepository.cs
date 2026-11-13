using CareNest_API.Data;
using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class CustomerSupportRequestRepository(CareNestDbContext db) : ICustomerSupportRequestRepository
{
    public async Task<(List<CustomerSupportRequest> Items, int Total)> GetRequestsAsync(
        CustomerSupportRequestListQuery query,
        Guid supportUserId,
        DateTime overdueThresholdUtc)
    {
        var requests = BuildRequestQuery();

        if (query.Mine)
            requests = requests.Where(request => request.AssignedSupportUserId == supportUserId);
        else if (query.AssignedSupportUserId.HasValue)
            requests = requests.Where(request => request.AssignedSupportUserId == query.AssignedSupportUserId.Value);
        if (query.RequesterUserId.HasValue)
            requests = requests.Where(request => request.RequesterUserId == query.RequesterUserId.Value);
        if (query.StatusValue.HasValue)
            requests = requests.Where(request => request.Status == query.StatusValue.Value);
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
        IncludeDetail(BuildRequestQuery().Where(request => request.Id == requestId))
            .AsSplitQuery()
            .FirstOrDefaultAsync();

    public Task<CustomerSupportRequest?> GetRequestForUpdateAsync(Guid requestId) =>
        IncludeUsers(db.CustomerSupportRequests.Where(request => !request.IsDeleted && request.Id == requestId))
            .FirstOrDefaultAsync();

    public Task<User?> GetActiveUserWithRolesAsync(Guid userId) =>
        db.Users
            .Include(user => user.UserRoles.Where(userRole => !userRole.IsDeleted))
                .ThenInclude(userRole => userRole.Role)
            .FirstOrDefaultAsync(user => user.Id == userId && !user.IsDeleted && user.Status == 1);

    public Task<bool> RelatedEntityExistsAsync(string relatedEntityType, Guid relatedEntityId) => relatedEntityType switch
    {
        "User" => db.Users.AnyAsync(user => user.Id == relatedEntityId && !user.IsDeleted),
        "CareRequest" => db.CareRequests.AnyAsync(request => request.Id == relatedEntityId && !request.IsDeleted),
        "CareApplication" => db.CareApplications.AnyAsync(application => application.Id == relatedEntityId && !application.IsDeleted),
        "BookingRecord" => db.BookingRecords.AnyAsync(booking => booking.Id == relatedEntityId && !booking.IsDeleted),
        "Contract" => db.Contracts.AnyAsync(contract => contract.Id == relatedEntityId && !contract.IsDeleted),
        "UserSubscription" => db.UserSubscriptions.AnyAsync(subscription => subscription.Id == relatedEntityId && !subscription.IsDeleted),
        _ => Task.FromResult(false)
    };

    public void AddRequest(CustomerSupportRequest request) => db.CustomerSupportRequests.Add(request);

    public void AddNote(CustomerSupportRequestNote note) => db.CustomerSupportRequestNotes.Add(note);

    public Task SaveChangesAsync() => db.SaveChangesAsync();

    private IQueryable<CustomerSupportRequest> BuildRequestQuery() =>
        db.CustomerSupportRequests.AsNoTracking().Where(request => !request.IsDeleted);

    private static IQueryable<CustomerSupportRequest> IncludeUsers(IQueryable<CustomerSupportRequest> requests) =>
        requests
            .Include(request => request.RequesterUser)
            .Include(request => request.AssignedSupportUser);

    private static IQueryable<CustomerSupportRequest> IncludeDetail(IQueryable<CustomerSupportRequest> requests) =>
        IncludeUsers(requests)
            .Include(request => request.CustomerSupportRequestNotes.Where(note => !note.IsDeleted))
                .ThenInclude(note => note.AuthorUser);
}
