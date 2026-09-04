using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;
    public class FaqRepository : IFaqRepository
    {
        private readonly CareNestDbContext _db;
        public FaqRepository(CareNestDbContext db)
        {
            _db = db;
        }

    public async Task<(List<FAQ> Items, int TotalCount)> GetPagedAsync(
    string? search,
    bool? isActive,
    string? category,
    int page,
    int pageSize)
    {
        var query = _db.FAQs.AsQueryable();

        if (!string.IsNullOrWhiteSpace(search))
        {
            var normalized = search.Trim().ToLower();
            query = query.Where(f =>
                f.Question.ToLower().Contains(normalized) ||
                f.Answer.ToLower().Contains(normalized) ||
                (f.Category != null && f.Category.ToLower().Contains(normalized)));
        }

        if (isActive.HasValue)
            query = query.Where(f => f.IsActive == isActive.Value);

        if (!string.IsNullOrWhiteSpace(category))
            query = query.Where(f => f.Category != null && f.Category == category.Trim());

        var totalCount = await query.CountAsync();
        var items = await query
            .OrderBy(f => f.SortOrder)
            .ThenByDescending(f => f.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        return (items, totalCount);
    }

    public async Task<List<string>> GetDistinctCategoriesAsync() =>
        await _db.FAQs
            .Where(f => f.Category != null)
            .Select(f => f.Category!)
            .Distinct()
            .OrderBy(c => c)
            .ToListAsync();

    public async Task<FAQ?> GetByIdAsync(Guid id) =>
        await _db.FAQs.FirstOrDefaultAsync(f => f.Id == id);

    public void Add(FAQ faq) => _db.FAQs.Add(faq);
    public async Task<int> GetMaxSortOrderAsync() =>
        await _db.FAQs
            .Select(f => (int?)f.SortOrder)
            .MaxAsync() ?? 0;

    public async Task SaveChangesAsync() => await _db.SaveChangesAsync();


}

