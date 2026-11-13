namespace CareNest_API.DTOs.Manager;

public sealed class ManagerBusinessReportQuery
{
    public string? Format { get; set; }
    public DateTime? FromDateUtc { get; set; }
    public DateTime? ToDateUtc { get; set; }
    public int? Status { get; set; }
    public int? Severity { get; set; }
    public int? ModerationStatus { get; set; }
    public string? Role { get; set; }
    public Guid? PlanId { get; set; }
}

public sealed record ManagerBusinessReportData(
    string ReportType,
    IReadOnlyList<string> Headers,
    IReadOnlyList<IReadOnlyList<string>> Rows);

public sealed record ManagerBusinessReportFile(
    byte[] Content,
    string ContentType,
    string FileName);

public sealed class ManagerBusinessSummaryQuery
{
    public DateTime? FromDateUtc { get; set; }
    public DateTime? ToDateUtc { get; set; }
}

public sealed record ManagerBusinessSummaryResponse(
    DateTime FromDateUtc,
    DateTime ToDateUtc,
    int NewUsers,
    int NewCareRequests,
    int ApprovedCareRequests,
    int Applications,
    int ConfirmedBookings,
    int FullySignedContracts,
    int CompletedCareTasks,
    int OverdueCareTasks,
    int ReportsCreated,
    int ReportsResolved,
    int ActiveSubscriptions);
