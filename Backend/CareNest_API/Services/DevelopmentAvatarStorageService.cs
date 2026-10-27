using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Http;
using System.Text.RegularExpressions;

namespace CareNest_API.Services;

// Local uploads are available only in Development without Azure credentials.
public sealed class DevelopmentAvatarStorageService : IAzureBlobStorageService
{
    private const string Prefix = "/uploads/avatars/";
    private readonly string _avatarRoot;
    private readonly IHttpContextAccessor _httpContext;

    public DevelopmentAvatarStorageService(IWebHostEnvironment environment, IHttpContextAccessor httpContext)
    {
        if (!environment.IsDevelopment())
            throw new InvalidOperationException("Local avatar storage is restricted to Development.");
        _avatarRoot = Path.GetFullPath(Path.Combine(
            environment.WebRootPath ?? Path.Combine(environment.ContentRootPath, "wwwroot"),
            "uploads", "avatars"));
        _httpContext = httpContext;
    }

    public async Task<string> UploadAvatarAsync(Guid userId, IFormFile file, CancellationToken cancellationToken = default)
    {
        var extension = AzureBlobStorageService.ValidateAvatar(file);
        var relative = $"{userId:N}/{Guid.NewGuid():N}{extension}";
        var path = Path.Combine(_avatarRoot, relative.Replace('/', Path.DirectorySeparatorChar));
        Directory.CreateDirectory(Path.GetDirectoryName(path)!);
        await using var destination = new FileStream(path, FileMode.CreateNew, FileAccess.Write, FileShare.None);
        await file.CopyToAsync(destination, cancellationToken);
        return Prefix + relative;
    }

    public Task DeleteAvatarIfManagedAsync(string? avatarReference, CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();
        // Delete only files created by this provider, never arbitrary URLs or paths.
        if (avatarReference != null && Regex.IsMatch(avatarReference,
                @"^/uploads/avatars/[a-f0-9]{32}/[a-f0-9]{32}\.(jpg|png|webp)$"))
        {
            var relative = avatarReference[Prefix.Length..].Replace('/', Path.DirectorySeparatorChar);
            File.Delete(Path.Combine(_avatarRoot, relative));
        }
        return Task.CompletedTask;
    }

    public string? CreateAvatarReadUrl(string? avatarReference)
    {
        if (avatarReference?.StartsWith("blob://", StringComparison.OrdinalIgnoreCase) == true)
            return null; // Azure blobs cannot be read without Azure credentials.
        if (avatarReference?.StartsWith(Prefix, StringComparison.Ordinal) != true)
            return avatarReference;
        var request = _httpContext.HttpContext?.Request;
        return request == null ? avatarReference
            : $"{request.Scheme}://{request.Host}{request.PathBase}{avatarReference}";
    }
}
