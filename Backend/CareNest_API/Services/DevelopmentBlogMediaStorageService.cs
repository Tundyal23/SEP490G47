using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

/// <summary>Local-only equivalent of the public blog-media container for Development.</summary>
public sealed class DevelopmentBlogMediaStorageService : IBlogMediaStorageService
{
    private readonly string _root;

    public DevelopmentBlogMediaStorageService(IWebHostEnvironment environment)
    {
        if (!environment.IsDevelopment())
            throw new InvalidOperationException("Local blog media storage is restricted to Development.");

        _root = Path.GetFullPath(Path.Combine(
            environment.WebRootPath ?? Path.Combine(environment.ContentRootPath, "wwwroot"),
            "uploads", "blog-media"));
    }

    public async Task<string> UploadImageAsync(Guid moderatorUserId, IFormFile file, CancellationToken cancellationToken)
    {
        var (extension, _) = BlogMediaStorageService.ValidateImage(file);
        var relative = $"images/{DateTime.UtcNow:yyyy/MM}/{Guid.NewGuid():N}{extension}";
        var path = Path.Combine(_root, relative.Replace('/', Path.DirectorySeparatorChar));
        Directory.CreateDirectory(Path.GetDirectoryName(path)!);

        await using var destination = new FileStream(path, FileMode.CreateNew, FileAccess.Write, FileShare.None);
        await file.CopyToAsync(destination, cancellationToken);

        return relative;
    }

    public Task<BlogMediaReadResult?> OpenReadAsync(string blobName, CancellationToken cancellationToken)
    {
        if (!BlogMediaPath.IsValid(blobName)) return Task.FromResult<BlogMediaReadResult?>(null);

        var path = Path.GetFullPath(Path.Combine(_root, blobName.Replace('/', Path.DirectorySeparatorChar)));
        if (!path.StartsWith(_root + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase)
            || !File.Exists(path))
        {
            return Task.FromResult<BlogMediaReadResult?>(null);
        }

        Stream content = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.Read);
        return Task.FromResult<BlogMediaReadResult?>(
            new BlogMediaReadResult(content, GetContentType(Path.GetExtension(path))));
    }

    private static string GetContentType(string extension) => extension.ToLowerInvariant() switch
    {
        ".png" => "image/png",
        ".webp" => "image/webp",
        ".gif" => "image/gif",
        _ => "image/jpeg"
    };
}
