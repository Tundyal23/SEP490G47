using CareNest_API.Data;
using CareNest_API.DTOs.Finance;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class FinanceReportRepository(CareNestDbContext db) : IFinanceReportRepository
{
    public async Task<FinanceReportSummary> GetSummaryAsync(FinanceReportQuery query)
    {
        var transactions = FilterTransactions(query);
        var successful = transactions.Where(transaction => transaction.Status == 2);

        var planRows = await (
            from transaction in successful
            join subscription in db.UserSubscriptions.AsNoTracking().Where(subscription => !subscription.IsDeleted)
                on transaction.Id equals subscription.PaymentTransactionId
            join plan in db.SubscriptionPlans.AsNoTracking().Where(plan => !plan.IsDeleted)
                on subscription.SubscriptionPlanId equals plan.Id
            group transaction by plan.Name into grouping
            orderby grouping.Sum(transaction => transaction.Amount) descending
            select new
            {
                PlanName = grouping.Key,
                Revenue = grouping.Sum(transaction => transaction.Amount),
                PaymentCount = grouping.Count()
            }).ToListAsync();

        var plans = planRows
            .Select(item => new FinanceRevenueByPlan(item.PlanName, item.Revenue, item.PaymentCount))
            .ToList();

        var providers = await successful
            .GroupBy(transaction => transaction.PaymentProvider)
            .Select(group => new { group.Key, Revenue = group.Sum(item => item.Amount), PaymentCount = group.Count() })
            .OrderByDescending(item => item.Revenue)
            .ToListAsync();

        return new FinanceReportSummary(
            query.FromDateUtc!.Value,
            query.ToDateUtc!.Value,
            await successful.SumAsync(transaction => (decimal?)transaction.Amount) ?? 0m,
            await successful.CountAsync(),
            await transactions.CountAsync(transaction => transaction.Status == 1 || transaction.Status == 5),
            await transactions.CountAsync(transaction => transaction.Status == 3),
            await db.UserSubscriptions.AsNoTracking().CountAsync(subscription => !subscription.IsDeleted && subscription.Status == 1 && subscription.StartDate <= query.ToDateUtc && subscription.EndDate >= query.FromDateUtc),
            await db.UserSubscriptions.AsNoTracking().CountAsync(subscription => !subscription.IsDeleted && subscription.CreatedAt >= query.FromDateUtc && subscription.CreatedAt <= query.ToDateUtc),
            plans,
            providers.Select(item => new FinanceRevenueByProvider(ProviderLabel(item.Key), item.Revenue, item.PaymentCount)).ToList());
    }

    public async Task<FinanceReportData> GetTransactionReportAsync(FinanceReportQuery query)
    {
        var transactions = await FilterTransactions(query)
            .Include(transaction => transaction.User)
            .Include(transaction => transaction.UserSubscriptions)
                .ThenInclude(subscription => subscription.SubscriptionPlan)
            .OrderByDescending(transaction => transaction.CreatedAt)
            .AsSplitQuery()
            .ToListAsync();

        return new FinanceReportData(
            ["Transaction ID", "User", "Email", "Plan", "Amount", "Status", "Payment Provider", "Gateway Reference", "Created At (UTC)", "Completed At (UTC)"],
            transactions.Select(transaction => (IReadOnlyList<string>)
            [
                transaction.Id.ToString(),
                $"{transaction.User.FirstName} {transaction.User.LastName}".Trim(),
                transaction.User.Email,
                transaction.UserSubscriptions.FirstOrDefault(subscription => !subscription.IsDeleted)?.SubscriptionPlan?.Name ?? string.Empty,
                transaction.Amount.ToString("0.##", System.Globalization.CultureInfo.InvariantCulture),
                StatusLabel(transaction.Status),
                ProviderLabel(transaction.PaymentProvider),
                transaction.PaymentGatewayTransactionId ?? string.Empty,
                transaction.CreatedAt.ToUniversalTime().ToString("yyyy-MM-dd HH:mm:ss"),
                transaction.CompletedAt?.ToUniversalTime().ToString("yyyy-MM-dd HH:mm:ss") ?? string.Empty
            ]).ToList());
    }

    public Task SaveChangesAsync() => db.SaveChangesAsync();

    private IQueryable<Models.Transaction> FilterTransactions(FinanceReportQuery query)
    {
        var transactions = db.Transactions.AsNoTracking().Where(transaction =>
            !transaction.IsDeleted && transaction.Type == 1 && transaction.CreatedAt >= query.FromDateUtc!.Value && transaction.CreatedAt <= query.ToDateUtc!.Value);

        if (query.PaymentProvider.HasValue)
            transactions = transactions.Where(transaction => transaction.PaymentProvider == query.PaymentProvider.Value);
        if (query.PlanId.HasValue)
            transactions = transactions.Where(transaction => transaction.UserSubscriptions.Any(subscription =>
                !subscription.IsDeleted && subscription.SubscriptionPlanId == query.PlanId.Value));

        return transactions;
    }

    private static string ProviderLabel(int provider) => provider switch
    {
        1 => "PayOS",
        2 => "Bank transfer (Casso)",
        _ => "Legacy / unknown"
    };

    private static string StatusLabel(int status) => status switch
    {
        1 => "Pending",
        2 => "Successful",
        3 => "Failed",
        5 => "Waiting for reconciliation",
        _ => $"Unknown ({status})"
    };
}
