using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class ManagerSubscriptionPlanRepository : IManagerSubscriptionPlanRepository
{
    private readonly CareNestDbContext _db;

    public ManagerSubscriptionPlanRepository(CareNestDbContext db) => _db = db;

    public Task<List<SubscriptionPlan>> GetPlansAsync() =>
        _db.SubscriptionPlans
            .AsNoTracking()
            .Where(plan => !plan.IsDeleted)
            .OrderBy(plan => plan.SortOrder)
            .ThenBy(plan => plan.Price)
            .ThenBy(plan => plan.Name)
            .ToListAsync();

    public Task<SubscriptionPlan?> GetPlanByIdAsync(Guid id) =>
        _db.SubscriptionPlans
            .AsNoTracking()
            .FirstOrDefaultAsync(plan => plan.Id == id && !plan.IsDeleted);

    public Task<SubscriptionPlan?> GetPlanForUpdateAsync(Guid id) =>
        _db.SubscriptionPlans.FirstOrDefaultAsync(plan => plan.Id == id && !plan.IsDeleted);

    public Task<List<SubscriptionPlan>> GetPlansForUpdateAsync(IReadOnlyCollection<Guid> ids) =>
        _db.SubscriptionPlans
            .Where(plan => ids.Contains(plan.Id) && !plan.IsDeleted)
            .ToListAsync();

    public Task<bool> ExistsNameAsync(string name, Guid? excludeId = null) =>
        _db.SubscriptionPlans.AnyAsync(plan =>
            !plan.IsDeleted &&
            plan.Name.ToLower() == name.ToLower() &&
            (!excludeId.HasValue || plan.Id != excludeId.Value));

    public async Task<int> GetNextSortOrderAsync() =>
        (await _db.SubscriptionPlans
            .Where(plan => !plan.IsDeleted)
            .Select(plan => (int?)plan.SortOrder)
            .MaxAsync() ?? 0) + 1;

    public async Task<IReadOnlyDictionary<Guid, int>> GetActiveSubscriberCountsAsync(
        IReadOnlyCollection<Guid> planIds,
        DateTime nowUtc)
    {
        if (planIds.Count == 0)
            return new Dictionary<Guid, int>();

        return await _db.UserSubscriptions
            .AsNoTracking()
            .Where(subscription =>
                planIds.Contains(subscription.SubscriptionPlanId) &&
                !subscription.IsDeleted &&
                subscription.Status == 1 &&
                subscription.EndDate >= nowUtc)
            .GroupBy(subscription => subscription.SubscriptionPlanId)
            .Select(group => new { PlanId = group.Key, Count = group.Count() })
            .ToDictionaryAsync(item => item.PlanId, item => item.Count);
    }

    public void Add(SubscriptionPlan plan) => _db.SubscriptionPlans.Add(plan);

    public Task SaveChangesAsync() => _db.SaveChangesAsync();
}
