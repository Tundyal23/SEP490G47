using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IManagerSubscriptionPlanRepository
{
    Task<List<SubscriptionPlan>> GetPlansAsync();
    Task<SubscriptionPlan?> GetPlanByIdAsync(Guid id);
    Task<SubscriptionPlan?> GetPlanForUpdateAsync(Guid id);
    Task<List<SubscriptionPlan>> GetPlansForUpdateAsync(IReadOnlyCollection<Guid> ids);
    Task<bool> ExistsNameAsync(string name, Guid? excludeId = null);
    Task<int> GetNextSortOrderAsync();
    Task<IReadOnlyDictionary<Guid, int>> GetActiveSubscriberCountsAsync(IReadOnlyCollection<Guid> planIds, DateTime nowUtc);
    void Add(SubscriptionPlan plan);
    Task SaveChangesAsync();
}
