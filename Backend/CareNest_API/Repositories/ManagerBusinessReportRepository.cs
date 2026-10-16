using CareNest_API.Data;
using CareNest_API.DTOs.Manager;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class ManagerBusinessReportRepository(CareNestDbContext db) : IManagerBusinessReportRepository
{
    public async Task<ManagerBusinessReportData> GetUsersAsync(ManagerBusinessReportQuery query)
    {
        var users = db.Users.AsNoTracking().Where(user =>
            !user.IsDeleted && user.CreatedAt >= query.FromDateUtc!.Value && user.CreatedAt <= query.ToDateUtc!.Value);

        if (query.Status.HasValue)
            users = users.Where(user => user.Status == query.Status.Value);
        if (!string.IsNullOrWhiteSpace(query.Role))
            users = users.Where(user => user.UserRoles.Any(userRole =>
                !userRole.IsDeleted && userRole.Role.Name == query.Role));

        var items = await users
            .Include(user => user.UserRoles.Where(userRole => !userRole.IsDeleted))
                .ThenInclude(userRole => userRole.Role)
            .OrderByDescending(user => user.CreatedAt)
            .ToListAsync();

        return new ManagerBusinessReportData(
            "users",
            ["User ID", "Full Name", "Email", "Phone", "Account Status", "Roles", "Email Confirmed", "Created At (UTC)"],
            items.Select(user => Row(
                user.Id,
                FullName(user.FirstName, user.LastName),
                user.Email,
                user.PhoneNumber,
                UserStatusLabel(user.Status),
                string.Join(", ", user.UserRoles.Select(userRole => userRole.Role.Name).OrderBy(name => name)),
                user.EmailConfirmed ? "Yes" : "No",
                user.CreatedAt)).ToList());
    }

    public async Task<ManagerBusinessReportData> GetCareRequestsAsync(ManagerBusinessReportQuery query)
    {
        var requests = db.CareRequests.AsNoTracking().Where(request =>
            !request.IsDeleted && request.CreatedAt >= query.FromDateUtc!.Value && request.CreatedAt <= query.ToDateUtc!.Value);

        if (query.Status.HasValue)
            requests = requests.Where(request => request.Status == query.Status.Value);
        if (query.ModerationStatus.HasValue)
            requests = requests.Where(request => request.ModerationStatus == query.ModerationStatus.Value);

        var items = await requests
            .Include(request => request.FamilyProfile).ThenInclude(profile => profile.User)
            .Include(request => request.CareApplications.Where(application => !application.IsDeleted))
            .OrderByDescending(request => request.CreatedAt)
            .AsSplitQuery()
            .ToListAsync();

        return new ManagerBusinessReportData(
            "care-requests",
            ["Care Request ID", "Title", "Family", "Family Email", "City", "District", "Request Status", "Moderation Status", "Applications", "Created At (UTC)"],
            items.Select(request => Row(
                request.Id,
                request.Title,
                FullName(request.FamilyProfile.User.FirstName, request.FamilyProfile.User.LastName),
                request.FamilyProfile.User.Email,
                request.City,
                request.District,
                CareRequestStatusLabel(request.Status),
                ModerationStatusLabel(request.ModerationStatus),
                request.CareApplications.Count,
                request.CreatedAt)).ToList());
    }

    public async Task<ManagerBusinessReportData> GetContractsAsync(ManagerBusinessReportQuery query)
    {
        var contracts = db.Contracts.AsNoTracking().Where(contract =>
            !contract.IsDeleted && contract.CreatedAt >= query.FromDateUtc!.Value && contract.CreatedAt <= query.ToDateUtc!.Value);

        if (query.Status.HasValue)
            contracts = contracts.Where(contract => contract.Status == query.Status.Value);

        var items = await contracts
            .Include(contract => contract.BookingRecord).ThenInclude(booking => booking.FamilyProfile).ThenInclude(profile => profile.User)
            .Include(contract => contract.BookingRecord).ThenInclude(booking => booking.CaregiverProfile).ThenInclude(profile => profile.User)
            .Include(contract => contract.BookingRecord).ThenInclude(booking => booking.CareApplication).ThenInclude(application => application.CareRequest)
            .OrderByDescending(contract => contract.CreatedAt)
            .AsSplitQuery()
            .ToListAsync();

        return new ManagerBusinessReportData(
            "contracts",
            ["Contract ID", "Care Request", "Family", "Family Email", "Caregiver", "Caregiver Email", "Signature Status", "Booking Start Date", "Booking End Date", "Signed At (UTC)", "Created At (UTC)"],
            items.Select(contract =>
            {
                var booking = contract.BookingRecord;
                return Row(
                    contract.Id,
                    booking.CareApplication.CareRequest.Title,
                    FullName(booking.FamilyProfile.User.FirstName, booking.FamilyProfile.User.LastName),
                    booking.FamilyProfile.User.Email,
                    FullName(booking.CaregiverProfile.User.FirstName, booking.CaregiverProfile.User.LastName),
                    booking.CaregiverProfile.User.Email,
                    contract.SignedByFamily && contract.SignedByCaregiver ? "Fully signed" : "Pending signature",
                    booking.StartDate,
                    booking.EndDate,
                    contract.SignedAt,
                    contract.CreatedAt);
            }).ToList());
    }

    public async Task<ManagerBusinessReportData> GetModerationReportsAsync(ManagerBusinessReportQuery query)
    {
        var reports = db.Reports.AsNoTracking().Where(report =>
            !report.IsDeleted && report.CreatedAt >= query.FromDateUtc!.Value && report.CreatedAt <= query.ToDateUtc!.Value);

        if (query.Status.HasValue)
            reports = reports.Where(report => report.Status == query.Status.Value);
        if (query.Severity.HasValue)
            reports = reports.Where(report => report.Severity == query.Severity.Value);

        var items = await reports
            .Include(report => report.ReporterUser)
            .Include(report => report.HandledByNavigation)
            .Include(report => report.ManagerDecidedByNavigation)
            .OrderByDescending(report => report.CreatedAt)
            .ToListAsync();

        return new ManagerBusinessReportData(
            "moderation-reports",
            ["Report ID", "Reporter", "Reporter Email", "Reported Entity Type", "Reported Entity ID", "Reason", "Workflow Status", "Severity", "Handled By", "Manager Decision", "Created At (UTC)", "Handled At (UTC)"],
            items.Select(report => Row(
                report.Id,
                FullName(report.ReporterUser.FirstName, report.ReporterUser.LastName),
                report.ReporterUser.Email,
                report.ReportedEntityType,
                report.ReportedEntityId,
                report.Reason,
                ReportStatusLabel(report.Status),
                SeverityLabel(report.Severity),
                report.HandledByNavigation == null ? null : FullName(report.HandledByNavigation.FirstName, report.HandledByNavigation.LastName),
                report.ManagerDecision,
                report.CreatedAt,
                report.HandledAt)).ToList());
    }

    public async Task<ManagerBusinessReportData> GetSubscriptionsAsync(ManagerBusinessReportQuery query)
    {
        var subscriptions = db.UserSubscriptions.AsNoTracking().Where(subscription =>
            !subscription.IsDeleted && subscription.CreatedAt >= query.FromDateUtc!.Value && subscription.CreatedAt <= query.ToDateUtc!.Value);

        if (query.Status.HasValue)
            subscriptions = subscriptions.Where(subscription => subscription.Status == query.Status.Value);
        if (query.PlanId.HasValue)
            subscriptions = subscriptions.Where(subscription => subscription.SubscriptionPlanId == query.PlanId.Value);

        var items = await subscriptions
            .Include(subscription => subscription.User)
            .Include(subscription => subscription.SubscriptionPlan)
            .OrderByDescending(subscription => subscription.CreatedAt)
            .ToListAsync();

        return new ManagerBusinessReportData(
            "subscriptions",
            ["Subscription ID", "User", "User Email", "Plan", "Price", "Start Date (UTC)", "End Date (UTC)", "Subscription Status", "Cancelled At (UTC)", "Created At (UTC)"],
            items.Select(subscription => Row(
                subscription.Id,
                FullName(subscription.User.FirstName, subscription.User.LastName),
                subscription.User.Email,
                subscription.SubscriptionPlan.Name,
                subscription.SubscriptionPlan.Price,
                subscription.StartDate,
                subscription.EndDate,
                SubscriptionStatusLabel(subscription.Status),
                subscription.CancelledAt,
                subscription.CreatedAt)).ToList());
    }

    public async Task<ManagerBusinessSummaryResponse> GetSummaryAsync(ManagerBusinessSummaryQuery query)
    {
        var fromUtc = query.FromDateUtc!.Value;
        var toUtc = query.ToDateUtc!.Value;

        var newUsers = await db.Users.AsNoTracking().CountAsync(user => !user.IsDeleted && user.CreatedAt >= fromUtc && user.CreatedAt <= toUtc);
        var requests = db.CareRequests.AsNoTracking().Where(request => !request.IsDeleted && request.CreatedAt >= fromUtc && request.CreatedAt <= toUtc);
        var applications = await db.CareApplications.AsNoTracking().CountAsync(application => !application.IsDeleted && application.CreatedAt >= fromUtc && application.CreatedAt <= toUtc);
        var bookings = await db.BookingRecords.AsNoTracking().CountAsync(booking => !booking.IsDeleted && booking.CreatedAt >= fromUtc && booking.CreatedAt <= toUtc && booking.FamilyConfirmedAt != null && booking.CaregiverConfirmedAt != null);
        var contracts = await db.Contracts.AsNoTracking().CountAsync(contract => !contract.IsDeleted && contract.CreatedAt >= fromUtc && contract.CreatedAt <= toUtc && contract.SignedByFamily && contract.SignedByCaregiver);
        var completedTasks = await db.CareTaskOccurrences.AsNoTracking().CountAsync(task => !task.IsDeleted && task.CompletedAt >= fromUtc && task.CompletedAt <= toUtc && task.Status == 2);
        var overdueTasks = await db.CareTaskOccurrences.AsNoTracking().CountAsync(task => !task.IsDeleted && task.ScheduledEndAtUtc >= fromUtc && task.ScheduledEndAtUtc <= toUtc && task.Status == 3);
        var reports = db.Reports.AsNoTracking().Where(report => !report.IsDeleted && report.CreatedAt >= fromUtc && report.CreatedAt <= toUtc);
        var subscriptions = await db.UserSubscriptions.AsNoTracking().CountAsync(subscription => !subscription.IsDeleted && subscription.Status == 1 && subscription.StartDate <= toUtc && subscription.EndDate >= fromUtc);

        return new ManagerBusinessSummaryResponse(
            fromUtc,
            toUtc,
            newUsers,
            await requests.CountAsync(),
            await requests.CountAsync(request => request.ModerationStatus == 2),
            applications,
            bookings,
            contracts,
            completedTasks,
            overdueTasks,
            await reports.CountAsync(),
            await reports.CountAsync(report => report.Status == 1 || report.Status == 3),
            subscriptions);
    }

    public Task SaveChangesAsync() => db.SaveChangesAsync();

    private static IReadOnlyList<string> Row(params object?[] values) => values
        .Select(value => value switch
        {
            null => string.Empty,
            DateTime dateTime => dateTime.ToUniversalTime().ToString("yyyy-MM-dd HH:mm:ss"),
            DateOnly dateOnly => dateOnly.ToString("yyyy-MM-dd"),
            decimal amount => amount.ToString("0.##", System.Globalization.CultureInfo.InvariantCulture),
            _ => value.ToString() ?? string.Empty
        })
        .ToArray();

    private static string FullName(string? firstName, string? lastName) => $"{firstName} {lastName}".Trim();

    private static string UserStatusLabel(int status) => status switch
    {
        1 => "Active",
        2 => "Inactive",
        3 => "Pending",
        4 => "Banned",
        _ => $"Unknown ({status})"
    };

    private static string CareRequestStatusLabel(int status) => status switch
    {
        1 => "Public",
        2 => "Hidden",
        3 => "Expired",
        _ => $"Unknown ({status})"
    };

    private static string ModerationStatusLabel(int status) => status switch
    {
        0 => "Pending",
        1 => "Rejected",
        2 => "Approved",
        _ => $"Unknown ({status})"
    };

    private static string ReportStatusLabel(int status) => status switch
    {
        0 => "Pending",
        1 => "Resolved by moderator",
        2 => "Escalated",
        3 => "Closed by manager",
        _ => $"Unknown ({status})"
    };

    private static string SeverityLabel(int severity) => severity switch
    {
        0 => "Normal",
        1 => "High",
        2 => "Critical",
        _ => $"Unknown ({severity})"
    };

    private static string SubscriptionStatusLabel(int status) => status switch
    {
        0 => "Inactive",
        1 => "Active",
        2 => "Cancelled",
        _ => $"Unknown ({status})"
    };
}
