using CareNest_API.DTOs.BlogCategory;

namespace CareNest_API.Services.Interfaces;
    public interface IBlogCategoryService
    {
    Task<BlogCategoryListResponse> ModeratorViewBlogCategoryListAsync(
        string? search, int page, int pageSize, bool? isDeleted = null);
    Task<(bool Success, int StatusCode, string Message, BlogCategoryDto? Data)>
        ModeratorViewBlogCategoryDetailAsync(Guid id);
    Task<(bool Success, int StatusCode, string Message, BlogCategoryDto? Data)>
        ModeratorCreateBlogCategoryAsync(CreateBlogCategoryRequest req, Guid? createdBy);
    Task<(bool Success, int StatusCode, string Message)>
        ModeratorUpdateBlogCategoryAsync(Guid id, UpdateBlogCategoryRequest req, Guid? updatedBy);
    Task<(bool Success, int StatusCode, string Message)>
        ModeratorToggleCategoryStatusAsync(Guid id, bool activate, Guid moderatorUserId);
}

