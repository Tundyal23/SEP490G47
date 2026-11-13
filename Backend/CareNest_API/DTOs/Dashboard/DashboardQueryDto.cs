namespace CareNest_API.DTOs.Dashboard;

public class DashboardModerationEventQueryDto
{
    public DateTime Date { get; set; }
    public int Status { get; set; }
}

public class DashboardRevenueEventQueryDto
{
    public DateTime Date { get; set; }
    public decimal Revenue { get; set; }
}

public class DashboardMonthlyRevenueQueryDto
{
    public int Year { get; set; }
    public int Month { get; set; }
    public decimal Revenue { get; set; }
}

public class DashboardRecentTransactionQueryDto
{
    public Guid Id { get; set; }
    public decimal Amount { get; set; }
    public int Status { get; set; }
    public int Type { get; set; }
    public string? Description { get; set; }
    public DateTime CreatedAt { get; set; }
    public string? UserName { get; set; }
    public string? UserEmail { get; set; }
}

public class DashboardMonthlySubscriptionQueryDto
{
    public int Year { get; set; }
    public int Month { get; set; }
    public int Count { get; set; }
}

public class DashboardManagerCareOperationsQueryDto
{
    public int TotalCareRequests { get; set; }
    public int PendingModerationCareRequests { get; set; }
    public int PublicCareRequests { get; set; }
    public int HiddenCareRequests { get; set; }
    public int ExpiredCareRequests { get; set; }
    public int RejectedCareRequests { get; set; }
    public int TotalApplications { get; set; }
    public int PendingApplications { get; set; }
    public int ApprovedApplications { get; set; }
    public int RejectedApplications { get; set; }
    public int WithdrawnApplications { get; set; }
    public int TotalBookings { get; set; }
    public int ConfirmedBookings { get; set; }
    public int UpcomingBookings { get; set; }
    public int ActiveBookings { get; set; }
}

public class DashboardManagerContractOverviewQueryDto
{
    public int TotalContracts { get; set; }
    public int FullySignedContracts { get; set; }
    public int PendingSignatureContracts { get; set; }
    public int ActiveContracts { get; set; }
    public int CompletedContracts { get; set; }
}

public class DashboardManagerActivityOverviewQueryDto
{
    public int ActivitiesLast24Hours { get; set; }
    public int ActivitiesLast7Days { get; set; }
    public List<DashboardManagerRecentActivityQueryDto> RecentActivities { get; set; } = new();
}

public class DashboardManagerRecentActivityQueryDto
{
    public string Action { get; set; } = string.Empty;
    public string? EntityType { get; set; }
    public string? ActorName { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class DashboardAdminGovernanceQueryDto
{
    public int TotalUsers { get; set; }
    public int ActiveUsers { get; set; }
    public int InactiveUsers { get; set; }
    public int PendingUsers { get; set; }
    public int BannedUsers { get; set; }
    public int NewUsersLast7Days { get; set; }
    public int Families { get; set; }
    public int Caregivers { get; set; }
    public int Admins { get; set; }
    public int Managers { get; set; }
    public int Moderators { get; set; }
    public int FinanceStaff { get; set; }
    public int TotalSkills { get; set; }
    public int ActiveSkills { get; set; }
    public int InactiveSkills { get; set; }
    public int TotalContractTemplates { get; set; }
    public int ActiveContractTemplates { get; set; }
    public int InactiveContractTemplates { get; set; }
    public int ActiveAnnouncements { get; set; }
    public int ArchivedAnnouncements { get; set; }
    public int AnnouncementsCreatedLast7Days { get; set; }
    public int AuditActivitiesLast24Hours { get; set; }
    public int AuditActivitiesLast7Days { get; set; }
    public List<DashboardRecentAuditActivityQueryDto> RecentAuditActivities { get; set; } = new();
}

public class DashboardRecentAuditActivityQueryDto
{
    public string Action { get; set; } = string.Empty;
    public string? EntityType { get; set; }
    public string? ActorName { get; set; }
    public DateTime CreatedAt { get; set; }
}
