using CareNest_API.Data;
using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class CustomerSupportCustomerInformationRepository(CareNestDbContext db)
    : ICustomerSupportCustomerInformationRepository
{
    public async Task<(List<User> Items, int Total)> SearchCustomersAsync(CustomerInformationSearchQuery query)
    {
        var customers = BuildCustomerQuery();

        if (!string.IsNullOrWhiteSpace(query.NormalizedRole))
        {
            var role = query.NormalizedRole;
            customers = customers.Where(user => user.UserRoles.Any(userRole =>
                !userRole.IsDeleted && !userRole.Role.IsDeleted && userRole.Role.Name == role));
        }

        if (query.StatusValue.HasValue)
            customers = customers.Where(user => user.Status == query.StatusValue.Value);

        if (!string.IsNullOrWhiteSpace(query.Search))
        {
            var search = query.Search.Trim();
            customers = customers.Where(user =>
                user.Email.Contains(search) ||
                user.FirstName.Contains(search) ||
                user.LastName.Contains(search) ||
                (user.FirstName + " " + user.LastName).Contains(search) ||
                (user.PhoneNumber != null && user.PhoneNumber.Contains(search)));
        }

        var total = await customers.CountAsync();
        var items = await customers
            .OrderBy(user => user.FirstName)
            .ThenBy(user => user.LastName)
            .ThenBy(user => user.Email)
            .Skip((query.Page - 1) * query.PageSize)
            .Take(query.PageSize)
            .Include(user => user.UserRoles.Where(userRole => !userRole.IsDeleted))
                .ThenInclude(userRole => userRole.Role)
            .AsSplitQuery()
            .ToListAsync();

        return (items, total);
    }

    public Task<User?> GetCustomerWithProfileAsync(Guid customerUserId) =>
        BuildCustomerQuery()
            .Where(user => user.Id == customerUserId)
            .Include(user => user.UserRoles.Where(userRole => !userRole.IsDeleted))
                .ThenInclude(userRole => userRole.Role)
            .Include(user => user.FamilyProfile)
            .Include(user => user.CaregiverProfileUser)
                .ThenInclude(profile => profile!.CaregiverSkills.Where(skill => !skill.IsDeleted))
                    .ThenInclude(skill => skill.Skill)
            .AsSplitQuery()
            .FirstOrDefaultAsync();

    public async Task<(int CareRequests, int Applications, int Contracts, int Notifications, int UnreadNotifications)> GetSummaryAsync(
        Guid customerUserId)
    {
        var careRequests = BuildRelevantCareRequestsQuery(customerUserId);
        var applications = BuildRelevantApplicationsQuery(customerUserId);
        var contracts = BuildRelevantContractsQuery(customerUserId);
        var notifications = db.Notifications.AsNoTracking()
            .Where(notification => !notification.IsDeleted && notification.UserId == customerUserId);

        return (
            await careRequests.CountAsync(),
            await applications.CountAsync(),
            await contracts.CountAsync(),
            await notifications.CountAsync(),
            await notifications.CountAsync(notification => !notification.IsRead));
    }

    public async Task<(List<CareRequest> Items, int Total)> GetCareRequestsAsync(
        Guid customerUserId,
        CustomerInformationPageQuery query)
    {
        var careRequests = BuildRelevantCareRequestsQuery(customerUserId);
        var total = await careRequests.CountAsync();
        var items = await careRequests
            .OrderByDescending(request => request.CreatedAt)
            .ThenByDescending(request => request.Id)
            .Skip((query.Page - 1) * query.PageSize)
            .Take(query.PageSize)
            .Include(request => request.FamilyProfile)
                .ThenInclude(profile => profile.User)
            .AsSplitQuery()
            .ToListAsync();

        return (items, total);
    }

    public async Task<(List<CareApplication> Items, int Total)> GetApplicationsAsync(
        Guid customerUserId,
        CustomerInformationPageQuery query)
    {
        var applications = BuildRelevantApplicationsQuery(customerUserId);
        var total = await applications.CountAsync();
        var items = await applications
            .OrderByDescending(application => application.CreatedAt)
            .ThenByDescending(application => application.Id)
            .Skip((query.Page - 1) * query.PageSize)
            .Take(query.PageSize)
            .Include(application => application.CareRequest)
                .ThenInclude(request => request.FamilyProfile)
                    .ThenInclude(profile => profile.User)
            .Include(application => application.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .AsSplitQuery()
            .ToListAsync();

        return (items, total);
    }

    public async Task<(List<Contract> Items, int Total)> GetContractsAsync(
        Guid customerUserId,
        CustomerInformationPageQuery query)
    {
        var contracts = BuildRelevantContractsQuery(customerUserId);
        var total = await contracts.CountAsync();
        var items = await contracts
            .OrderByDescending(contract => contract.CreatedAt)
            .ThenByDescending(contract => contract.Id)
            .Skip((query.Page - 1) * query.PageSize)
            .Take(query.PageSize)
            .Include(contract => contract.BookingRecord)
                .ThenInclude(booking => booking.FamilyProfile)
                    .ThenInclude(profile => profile.User)
            .Include(contract => contract.BookingRecord)
                .ThenInclude(booking => booking.CaregiverProfile)
                    .ThenInclude(profile => profile.User)
            .Include(contract => contract.BookingRecord)
                .ThenInclude(booking => booking.CareApplication)
                    .ThenInclude(application => application.CareRequest)
            .AsSplitQuery()
            .ToListAsync();

        return (items, total);
    }

    public async Task<(List<Notification> Items, int Total)> GetNotificationsAsync(
        Guid customerUserId,
        CustomerInformationPageQuery query)
    {
        var notifications = db.Notifications.AsNoTracking()
            .Where(notification => !notification.IsDeleted && notification.UserId == customerUserId);
        var total = await notifications.CountAsync();
        var items = await notifications
            .OrderByDescending(notification => notification.CreatedAt)
            .ThenByDescending(notification => notification.Id)
            .Skip((query.Page - 1) * query.PageSize)
            .Take(query.PageSize)
            .ToListAsync();

        return (items, total);
    }

    public Task SaveChangesAsync() => db.SaveChangesAsync();

    private IQueryable<User> BuildCustomerQuery() =>
        db.Users.AsNoTracking()
            .Where(user => !user.IsDeleted)
            .Where(user => user.UserRoles.Any(userRole =>
                !userRole.IsDeleted && !userRole.Role.IsDeleted &&
                (userRole.Role.Name == "Family" || userRole.Role.Name == "Caregiver")));

    private IQueryable<CareRequest> BuildRelevantCareRequestsQuery(Guid customerUserId) =>
        db.CareRequests.AsNoTracking()
            .Where(request => !request.IsDeleted &&
                (request.FamilyProfile.UserId == customerUserId ||
                 request.CareApplications.Any(application =>
                     !application.IsDeleted && application.CaregiverProfile.UserId == customerUserId)));

    private IQueryable<CareApplication> BuildRelevantApplicationsQuery(Guid customerUserId) =>
        db.CareApplications.AsNoTracking()
            .Where(application => !application.IsDeleted &&
                (application.CaregiverProfile.UserId == customerUserId ||
                 application.CareRequest.FamilyProfile.UserId == customerUserId));

    private IQueryable<Contract> BuildRelevantContractsQuery(Guid customerUserId) =>
        db.Contracts.AsNoTracking()
            .Where(contract => !contract.IsDeleted && !contract.BookingRecord.IsDeleted &&
                (contract.BookingRecord.FamilyProfile.UserId == customerUserId ||
                 contract.BookingRecord.CaregiverProfile.UserId == customerUserId));
}
