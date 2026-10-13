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
