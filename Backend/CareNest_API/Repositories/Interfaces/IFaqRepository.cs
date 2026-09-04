using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;
    public interface IFaqRepository
    {
    Task<(List<FAQ> Items, int TotalCount)> GetPagedAsync(
       string? search,
       bool? isActive,
       string? category,
       int page,
       int pageSize);
    Task<List<string>> GetDistinctCategoriesAsync();
    Task<FAQ?> GetByIdAsync(Guid id);
    void Add(FAQ faq);
    Task<int> GetMaxSortOrderAsync();
    Task SaveChangesAsync();
}

