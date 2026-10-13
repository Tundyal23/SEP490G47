using CareNest_API.DTOs.BlogCategory;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;
    public class BlogCategoryService : IBlogCategoryService
{
    private readonly IBlogCategoryRepository _repo;
    private readonly IAuditLogService _auditLogService;

    public BlogCategoryService(IBlogCategoryRepository repo, IAuditLogService auditLogService)
    {
        _repo = repo;
        _auditLogService = auditLogService;
    }

    // ── List (paged) ──────────────────────────────────────────────────────
    public async Task<BlogCategoryListResponse> ModeratorViewBlogCategoryListAsync(
        string? search, int page, int pageSize, bool? isDeleted = null)
    {
        var (items, total) = await _repo.GetBlogCategoryListAsync(search, page, pageSize, isDeleted);

        var dtos = new List<BlogCategoryDto>();
        foreach (var c in items)
        {
            var count = await _repo.GetBlogCountAsync(c.Id);
            dtos.Add(MapToDto(c, count));
        }

        return new BlogCategoryListResponse
        {
            Items = dtos,
            TotalCount = total,
            Page = page,
            PageSize = pageSize
        };

    }

    // ── Get single ────────────────────────────────────────────────────────
    public async Task<(bool Success, int StatusCode, string Message, BlogCategoryDto? Data)>
        ModeratorViewBlogCategoryDetailAsync(Guid id)
    {
        var cat = await _repo.GetByIdAsync(id);
        if (cat == null) return (false, 404, "Không tìm thấy danh mục.", null);
        var count = await _repo.GetBlogCountAsync(id);
        return (true, 200, "OK", MapToDto(cat, count));
    }

    // ── Create ────────────────────────────────────────────────────────────
    public async Task<(bool Success, int StatusCode, string Message, BlogCategoryDto? Data)>
        ModeratorCreateBlogCategoryAsync(CreateBlogCategoryRequest req, Guid? createdBy)
    {
        if (string.IsNullOrWhiteSpace(req.Name))
            return (false, 400, "Name không được để trống.", null);
        if (string.IsNullOrWhiteSpace(req.Slug))
            return (false, 400, "Slug không được để trống.", null);

        var slug = req.Slug.Trim().ToLower();
        if (await _repo.SlugExistsAsync(slug))
            return (false, 409, $"Slug '{slug}' đã tồn tại.", null);

        var maxOrder = await _repo.GetMaxSortOrderAsync();

        var cat = new BlogCategory
        {
            Id = Guid.NewGuid(),
            Name = req.Name.Trim(),
            Slug = slug,
            SortOrder = maxOrder + 1,
            CreatedAt = DateTime.UtcNow,
            CreatedBy = createdBy,
            IsDeleted = false
        };

        _repo.Add(cat);
        if (createdBy.HasValue)
        {
            _auditLogService.Record(
                createdBy.Value,
                ModerationAuditActions.BlogCategoryCreated,
                "BlogCategory",
                cat.Id,
                null,
                new { categoryName = cat.Name, cat.Slug, cat.SortOrder, cat.IsDeleted });
        }
        await _repo.SaveChangesAsync();

        return (true, 201, "Tạo danh mục thành công.", MapToDto(cat, 0));
    }

    // ── Update ────────────────────────────────────────────────────────────
    public async Task<(bool Success, int StatusCode, string Message)>
        ModeratorUpdateBlogCategoryAsync(Guid id, UpdateBlogCategoryRequest req, Guid? updatedBy)
    {
        if (string.IsNullOrWhiteSpace(req.Name))
            return (false, 400, "Name không được để trống.");
        if (string.IsNullOrWhiteSpace(req.Slug))
            return (false, 400, "Slug không được để trống.");

        var cat = await _repo.GetByIdAsync(id);
        if (cat == null) return (false, 404, "Không tìm thấy danh mục.");

        var slug = req.Slug.Trim().ToLower();
        if (await _repo.SlugExistsAsync(slug, excludeId: id))
            return (false, 409, $"Slug '{slug}' đã tồn tại.");

        var oldSnapshot = new { categoryName = cat.Name, cat.Slug, cat.SortOrder, cat.IsDeleted };
        cat.Name = req.Name.Trim();
        cat.Slug = slug;
        cat.UpdatedAt = DateTime.UtcNow;
        cat.UpdatedBy = updatedBy;

        if (updatedBy.HasValue)
        {
            _auditLogService.Record(
                updatedBy.Value,
                ModerationAuditActions.BlogCategoryUpdated,
                "BlogCategory",
                cat.Id,
                oldSnapshot,
                new { categoryName = cat.Name, cat.Slug, cat.SortOrder, cat.IsDeleted });
        }
        await _repo.SaveChangesAsync();
        return (true, 200, "Cập nhật danh mục thành công.");
    }

    // ── Toggle Status ─────────────────────────────────────────────────────
    public async Task<(bool Success, int StatusCode, string Message)>
        ModeratorToggleCategoryStatusAsync(Guid id, bool activate, Guid moderatorUserId)
    {
        var cat = await _repo.GetByIdAsync(id);
        if (cat == null) return (false, 404, "Không tìm thấy danh mục.");

        if (!activate)
        {
            var blogCount = await _repo.GetBlogCountAsync(id);
            if (blogCount > 0)
                return (false, 400, "This blog category has blog");
        }

        var oldSnapshot = new { categoryName = cat.Name, cat.Slug, cat.SortOrder, cat.IsDeleted };
        _repo.ToggleStatus(cat, activate);
        cat.UpdatedAt = DateTime.UtcNow;
        cat.UpdatedBy = moderatorUserId;
        _auditLogService.Record(
            moderatorUserId,
            activate ? ModerationAuditActions.BlogCategoryActivated : ModerationAuditActions.BlogCategoryDeactivated,
            "BlogCategory",
            cat.Id,
            oldSnapshot,
            new { categoryName = cat.Name, cat.Slug, cat.SortOrder, cat.IsDeleted });
        await _repo.SaveChangesAsync();

        return (true, 200, activate ? "Đã kích hoạt danh mục." : "Đã hủy kích hoạt danh mục.");
    }

    // ── Helper ────────────────────────────────────────────────────────────
    private static BlogCategoryDto MapToDto(BlogCategory c, int blogCount) => new()
    {
        Id = c.Id,
        Name = c.Name,
        Slug = c.Slug,
        SortOrder = c.SortOrder,
        CreatedAt = c.CreatedAt,
        UpdatedAt = c.UpdatedAt,
        IsDeleted = c.IsDeleted,
        BlogCount = blogCount
    };
}

