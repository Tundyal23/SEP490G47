namespace CareNest_API.DTOs.Finance;

public class FinanceReportQuery
{
    public DateTime? FromDateUtc { get; set; }
    public DateTime? ToDateUtc { get; set; }
    public Guid? PlanId { get; set; }
    public int? PaymentProvider { get; set; }
    public int? Status { get; set; }
    public string? Format { get; set; }
}

public sealed class FinanceTransactionQuery : FinanceReportQuery
{
    public string? Search { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 10;
}

public sealed record FinanceReportSummary(
    DateTime FromDateUtc,
    DateTime ToDateUtc,
    decimal RecognizedRevenue,
    int SuccessfulPayments,
    int PendingPayments,
    int FailedPayments,
    int ActiveSubscriptions,
    int NewSubscriptions,
    IReadOnlyList<FinanceRevenueByPlan> RevenueByPlan,
    IReadOnlyList<FinanceRevenueByProvider> RevenueByProvider);

public sealed record FinanceRevenueByPlan(string PlanName, decimal Revenue, int PaymentCount);

public sealed record FinanceRevenueByProvider(string Provider, decimal Revenue, int PaymentCount);

public sealed record FinanceRevenueTrendPoint(DateTime DateUtc, decimal Revenue, int PaymentCount);

public sealed record FinanceTransactionListItem(
    Guid Id,
    string UserName,
    string Email,
    string? PlanName,
    decimal Amount,
    int Status,
    string StatusLabel,
    int PaymentProvider,
    string ProviderLabel,
    string? GatewayReference,
    DateTime CreatedAtUtc,
    DateTime? CompletedAtUtc);

public sealed record FinanceTransactionPage(
    IReadOnlyList<FinanceTransactionListItem> Items,
    int Page,
    int PageSize,
    int TotalCount,
    int TotalPages);

public sealed record FinanceDashboardData(
    FinanceReportSummary Summary,
    IReadOnlyList<FinanceRevenueTrendPoint> RevenueTrend,
    IReadOnlyList<FinanceTransactionListItem> RecentTransactions);

public sealed record FinanceReportData(
    IReadOnlyList<string> Headers,
    IReadOnlyList<IReadOnlyList<string>> Rows);

public sealed record FinanceReportFile(byte[] Content, string ContentType, string FileName);
