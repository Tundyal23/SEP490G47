using Microsoft.AspNetCore.Http;

namespace CareNest_API.Services.Interfaces;

public interface IBlogMediaStorageService
{
    Task<string> UploadImageAsync(Guid moderatorUserId, IFormFile file, CancellationToken cancellationToken);

    Task<BlogMediaReadResult?> OpenReadAsync(string blobName, CancellationToken cancellationToken);
}

public sealed class BlogMediaReadResult
{
    public BlogMediaReadResult(Stream content, string contentType)
    {
        Content = content;
        ContentType = contentType;
    }

    public Stream Content { get; }
    public string ContentType { get; }
}

public static class BlogMediaPath
{
    private static readonly HashSet<string> AllowedExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".jpg", ".jpeg", ".png", ".webp", ".gif"
    };

    public static bool IsValid(string? blobName) =>
        !string.IsNullOrWhiteSpace(blobName)
        && blobName.StartsWith("images/", StringComparison.Ordinal)
        && !blobName.Contains("..", StringComparison.Ordinal)
        && !blobName.Contains('\\')
        && AllowedExtensions.Contains(Path.GetExtension(blobName));
}
