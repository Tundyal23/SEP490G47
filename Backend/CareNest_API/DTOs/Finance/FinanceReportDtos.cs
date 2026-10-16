namespace CareNest_API.DTOs.Finance;

public sealed class FinanceReportQuery
{
    public DateTime? FromDateUtc { get; set; }
    public DateTime? ToDateUtc { get; set; }
    public Guid? PlanId { get; set; }
    public int? PaymentProvider { get; set; }
    public string? Format { get; set; }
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

public sealed record FinanceReportData(
    IReadOnlyList<string> Headers,
    IReadOnlyList<IReadOnlyList<string>> Rows);

public sealed record FinanceReportFile(byte[] Content, string ContentType, string FileName);
