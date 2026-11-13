using Azure;
using Azure.Storage.Blobs;
using Azure.Storage.Blobs.Models;
using CareNest_API.Options;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.Options;

namespace CareNest_API.Services;

/// <summary>Stores public editorial images used by published blog articles.</summary>
public sealed class BlogMediaStorageService : IBlogMediaStorageService
{
    private const long MaxImageSizeBytes = 10 * 1024 * 1024;
    private readonly BlobServiceClient _blobs;
    private readonly AzureBlobOptions _options;

    public BlogMediaStorageService(BlobServiceClient blobs, IOptions<AzureBlobOptions> options)
    {
        _blobs = blobs;
        _options = options.Value;
    }

    public async Task<string> UploadImageAsync(
        Guid moderatorUserId,
        IFormFile file,
        CancellationToken cancellationToken)
    {
        var (extension, contentType) = ValidateImage(file);
        var container = _blobs.GetBlobContainerClient(_options.BlogMediaContainer);
        // Blog media is served through CareNest's public API, so the Azure
        // container remains private even when account-level public access is disabled.
        await container.CreateIfNotExistsAsync(cancellationToken: cancellationToken);

        var blobName = $"images/{DateTime.UtcNow:yyyy/MM}/{Guid.NewGuid():N}{extension}";
        var blob = container.GetBlobClient(blobName);
        await using var stream = file.OpenReadStream();
        await blob.UploadAsync(stream, new BlobUploadOptions
        {
            HttpHeaders = new BlobHttpHeaders
            {
                ContentType = contentType,
                CacheControl = "public, max-age=2592000"
            },
            Metadata = new Dictionary<string, string>
            {
                ["uploadedBy"] = moderatorUserId.ToString("N"),
                ["purpose"] = "blog"
            }
        }, cancellationToken);

        return blobName;
    }

    public async Task<BlogMediaReadResult?> OpenReadAsync(string blobName, CancellationToken cancellationToken)
    {
        if (!BlogMediaPath.IsValid(blobName)) return null;

        var blob = _blobs.GetBlobContainerClient(_options.BlogMediaContainer).GetBlobClient(blobName);
        try
        {
            var response = await blob.DownloadStreamingAsync(cancellationToken: cancellationToken);
            return new BlogMediaReadResult(
                response.Value.Content,
                response.Value.Details.ContentType ?? GetContentType(blobName));
        }
        catch (RequestFailedException ex) when (ex.Status == 404)
        {
            return null;
        }
    }

    private static string GetContentType(string blobName) => Path.GetExtension(blobName).ToLowerInvariant() switch
    {
        ".png" => "image/png",
        ".webp" => "image/webp",
        ".gif" => "image/gif",
        _ => "image/jpeg"
    };

    internal static (string Extension, string ContentType) ValidateImage(IFormFile file)
    {
        if (file is null || file.Length <= 0)
            throw new InvalidOperationException("Vui lòng chọn ảnh để tải lên.");
        if (file.Length > MaxImageSizeBytes)
            throw new InvalidOperationException("Ảnh blog không được vượt quá 10 MB.");

        var extension = Path.GetExtension(file.FileName).ToLowerInvariant();
        using var stream = file.OpenReadStream();
        Span<byte> header = stackalloc byte[16];
        var bytesRead = 0;
        while (bytesRead < header.Length)
        {
            var read = stream.Read(header[bytesRead..]);
            if (read == 0) break;
            bytesRead += read;
        }

        var jpeg = bytesRead >= 3 && header[0] == 0xFF && header[1] == 0xD8 && header[2] == 0xFF;
        var png = bytesRead >= 8 && header[..8].SequenceEqual(new byte[] { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A });
        var webp = bytesRead >= 12 && header[..4].SequenceEqual("RIFF"u8) && header[8..12].SequenceEqual("WEBP"u8);
        var gif = bytesRead >= 6 && (header[..6].SequenceEqual("GIF87a"u8) || header[..6].SequenceEqual("GIF89a"u8));

        return extension switch
        {
            ".jpg" or ".jpeg" when jpeg => (".jpg", "image/jpeg"),
            ".png" when png => (".png", "image/png"),
            ".webp" when webp => (".webp", "image/webp"),
            ".gif" when gif => (".gif", "image/gif"),
            _ => throw new InvalidOperationException("Chỉ chấp nhận ảnh JPG, JPEG, PNG, WebP hoặc GIF hợp lệ.")
        };
    }
}
