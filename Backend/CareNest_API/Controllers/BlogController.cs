using CareNest_API.DTOs.Blog;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;

namespace CareNest_API.Controllers;
[ApiController]
[Route("api/[controller]")]
public class BlogController : ControllerBase
{
    private readonly IBlogService _blogService;
    private readonly IBlogMediaStorageService _blogMediaStorage;

    public BlogController(IBlogService blogService, IBlogMediaStorageService blogMediaStorage)
    {
        _blogService = blogService;
        _blogMediaStorage = blogMediaStorage;
    }

    // GET /api/Blog?search=...&page=1&pageSize=9&categoryId=...&sort=newest
    // Public endpoint — chỉ trả về bài đã Published và chưa xoá
    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> GetPublicBlogList(
        [FromQuery] string? search = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 9,
        [FromQuery] Guid? categoryId = null,
        [FromQuery] string? sort = null)
    {
        // Bắt buộc status=1 (Published) và isDeleted=false cho endpoint công khai
        var result = await _blogService.ModeratorViewBlogListAsync(
            search, page, pageSize,
            status: 1, isDeleted: false,
            categoryId, sort);
        return Ok(new { success = true, data = result });
    }

    // GET /api/Blog/moderator-view-blog-list
    [HttpGet("moderator-view-blog-list")]
    [Authorize(Roles = "Moderator")]
    public async Task<IActionResult> ModeratorViewBlogList(
        [FromQuery] string? search = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 5,
        [FromQuery] int? status = null,
        [FromQuery] bool? isDeleted = null,
        [FromQuery] Guid? categoryId = null,
        [FromQuery] string? sort = null)
    {
        var result = await _blogService.ModeratorViewBlogListAsync(search, page, pageSize, status, isDeleted, categoryId, sort);
        return Ok(new { success = true, data = result });
    }

    // GET /api/Blog/moderator-view-blog-detail/{id}
    [HttpGet("moderator-view-blog-detail/{id:guid}")]
    [Authorize(Roles = "Moderator")]
    public async Task<IActionResult> ModeratorViewBlogDetail(Guid id)
    {
        var (ok, code, msg, data) = await _blogService.ModeratorViewBlogDetailAsync(id);
        if (!ok) return StatusCode(code, new { success = false, message = msg });
        return Ok(new { success = true, data });
    }

    // GET /api/Blog/by-slug/{slug} — trang chi tiết công khai
    [HttpGet("by-slug/{slug}")]
    [AllowAnonymous]
    public async Task<IActionResult> GetBlogBySlug(string slug)
    {
        if (string.IsNullOrWhiteSpace(slug))
            return BadRequest(new { success = false, message = "Slug không hợp lệ." });

        var (ok, code, msg, data) = await _blogService.GetBlogBySlugAsync(slug);
        if (!ok) return StatusCode(code, new { success = false, message = msg });
        return Ok(new { success = true, data });
    }

    // GET /api/Blog/categories — cho dropdown lọc danh mục
    [HttpGet("categories")]
    [AllowAnonymous]
    public async Task<IActionResult> GetCategories()
    {
        var result = await _blogService.GetActiveCategoriesAsync();
        return Ok(new { success = true, data = result });
    }

    // GET /api/Blog/media/images/... — public editorial media from private blob storage.
    [HttpGet("media/{*blobName}")]
    [AllowAnonymous]
    public async Task<IActionResult> GetBlogMedia(string blobName, CancellationToken cancellationToken)
    {
        var media = await _blogMediaStorage.OpenReadAsync(blobName, cancellationToken);
        if (media is null) return NotFound();
        return File(media.Content, media.ContentType, enableRangeProcessing: true);
    }

    // POST /api/Blog/moderator-create-blog
    [HttpPost("moderator-create-blog")]
    [Authorize(Roles = "Moderator")]
    public async Task<IActionResult> ModeratorCreateBlog([FromBody] CreateBlogRequest req)
    {
        var userId = GetUserId();
        if (userId == null)
            return Unauthorized(new { success = false, message = "Bạn cần đăng nhập." });

        var (ok, code, msg, data) = await _blogService.ModeratorCreateBlogAsync(req, userId.Value);
        if (!ok) return StatusCode(code, new { success = false, message = msg });
        return StatusCode(201, new { success = true, message = msg, data });
    }

    // POST /api/Blog/moderator-upload-image
    // The returned URL is intended for an img src inside Blogs.Content or ThumbnailUrl.
    [HttpPost("moderator-upload-image")]
    [Authorize(Roles = "Moderator")]
    [RequestSizeLimit(10 * 1024 * 1024)]
    public async Task<IActionResult> ModeratorUploadImage([FromForm] UploadBlogImageRequest request, CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        if (!userId.HasValue)
            return Unauthorized(new { success = false, message = "Không xác định được Moderator hiện tại." });
        if (request.File is null)
            return BadRequest(new { success = false, message = "Vui lòng chọn ảnh để tải lên." });

        try
        {
            var blobName = await _blogMediaStorage.UploadImageAsync(userId.Value, request.File, cancellationToken);
            var url = $"{Request.Scheme}://{Request.Host}{Request.PathBase}/api/Blog/media/{blobName}";
            return Ok(new { success = true, data = new BlogMediaUploadDto { Url = url } });
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(new { success = false, message = ex.Message });
        }
        catch (Azure.RequestFailedException)
        {
            return StatusCode(StatusCodes.Status503ServiceUnavailable, new
            {
                success = false,
                message = "Kho lưu trữ ảnh đang tạm thời không khả dụng. Vui lòng thử lại sau."
            });
        }
    }

    // PUT /api/Blog/moderator-update-blog/{id}
    [HttpPut("moderator-update-blog/{id:guid}")]
    [Authorize(Roles = "Moderator")]
    public async Task<IActionResult> ModeratorUpdateBlog(Guid id, [FromBody] UpdateBlogRequest req)
    {
        var userId = GetUserId();
        if (!userId.HasValue)
            return Unauthorized(new { success = false, message = "Không xác định được Moderator hiện tại." });
        var (ok, code, msg) = await _blogService.ModeratorUpdateBlogAsync(id, req, userId);
        if (!ok) return StatusCode(code, new { success = false, message = msg });
        return Ok(new { success = true, message = msg });
    }

    // PUT /api/Blog/moderator-toggle-blog-status/{id}
    [HttpPut("moderator-toggle-blog-status/{id:guid}")]
    [Authorize(Roles = "Moderator")]
    public async Task<IActionResult> ModeratorToggleBlogStatus(Guid id, [FromQuery] bool activate)
    {
        var userId = GetUserId();
        if (!userId.HasValue)
            return Unauthorized(new { success = false, message = "Không xác định được Moderator hiện tại." });
        var (ok, code, msg) = await _blogService.ModeratorToggleBlogStatusAsync(id, activate, userId.Value);
        if (!ok) return StatusCode(code, new { success = false, message = msg });
        return Ok(new { success = true, message = msg });
    }

    private Guid? GetUserId()
    {
        var claim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        return Guid.TryParse(claim, out var id) ? id : null;
    }
}

