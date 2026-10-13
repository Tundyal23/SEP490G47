using CareNest_API.Data;
using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class CustomerSupportWorkQueueRepository(CareNestDbContext db)
    : ICustomerSupportWorkQueueRepository
{
    public async Task<CustomerSupportWorkQueueSummaryResponse> GetSummaryAsync(
        Guid supportUserId,
        DateTime overdueThresholdUtc)
    {
        var requests = BuildOpenRequestQuery();

        return new CustomerSupportWorkQueueSummaryResponse
        {
            ReceivedRequests = await requests.CountAsync(request =>
                request.Status == (int)CustomerSupportRequestStatus.Received),
            InProgressRequests = await requests.CountAsync(request =>
                request.Status == (int)CustomerSupportRequestStatus.InProgress),
            MyOpenRequests = await requests.CountAsync(request =>
                request.AssignedSupportUserId == supportUserId),
            UnassignedOpenRequests = await requests.CountAsync(request =>
                request.AssignedSupportUserId == null),
            OverdueOpenRequests = await requests.CountAsync(request =>
                request.CreatedAt <= overdueThresholdUtc)
        };
    }

    public async Task<IReadOnlyList<CustomerSupportRequest>> GetPriorityItemsAsync(
        Guid supportUserId,
        DateTime overdueThresholdUtc,
        int limit)
    {
        return await BuildOpenRequestQuery()
            .Where(request =>
                request.AssignedSupportUserId == supportUserId ||
                request.AssignedSupportUserId == null)
            .Include(request => request.RequesterUser)
            .Include(request => request.AssignedSupportUser)
            .OrderByDescending(request => request.CreatedAt <= overdueThresholdUtc)
            .ThenByDescending(request => request.AssignedSupportUserId == supportUserId)
            .ThenBy(request => request.CreatedAt)
            .ThenBy(request => request.Id)
            .Take(limit)
            .ToListAsync();
    }

    private IQueryable<CustomerSupportRequest> BuildOpenRequestQuery() =>
        db.CustomerSupportRequests
            .AsNoTracking()
            .Where(request =>
                !request.IsDeleted &&
                request.Status <= (int)CustomerSupportRequestStatus.InProgress);
}
