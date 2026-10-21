using Azure.Storage.Blobs;
using Azure.Storage.Blobs.Models;
using Azure.Storage.Sas;
using CareNest_API.Options;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.Options;

namespace CareNest_API.Services;

public sealed class ReportMediaStorageService : IReportMediaStorageService
{
    public const string ReferencePrefix = "blob://report-media/";
    private readonly BlobServiceClient _blobs;
    private readonly AzureBlobOptions _options;

    public ReportMediaStorageService(BlobServiceClient blobs, IOptions<AzureBlobOptions> options)
    {
        _blobs = blobs;
        _options = options.Value;
    }

    public async Task<StoredReportMedia> UploadAsync(Guid reporterUserId, IFormFile file, CancellationToken cancellationToken)
    {
        var (extension, contentType) = ValidateFile(file);
        var container = _blobs.GetBlobContainerClient(_options.ReportMediaContainer);
        await container.CreateIfNotExistsAsync(PublicAccessType.None, cancellationToken: cancellationToken);
        var blobName = $"{reporterUserId:N}/{DateTime.UtcNow:yyyy/MM}/{Guid.NewGuid():N}{extension}";
        var blob = container.GetBlobClient(blobName);
        await using var stream = file.OpenReadStream();
        await blob.UploadAsync(stream, new BlobUploadOptions
        {
            HttpHeaders = new BlobHttpHeaders { ContentType = contentType, CacheControl = "private, max-age=900" },
            Metadata = new Dictionary<string, string> { ["reporterUserId"] = reporterUserId.ToString("N") }
        }, cancellationToken);
        return new StoredReportMedia(ReferencePrefix + blobName, contentType);
    }

    public async Task DeleteIfManagedAsync(string reference, CancellationToken cancellationToken)
    {
        if (!TryGetBlobName(reference, out var blobName)) return;
        var container = _blobs.GetBlobContainerClient(_options.ReportMediaContainer);
        await container.GetBlobClient(blobName).DeleteIfExistsAsync(DeleteSnapshotsOption.IncludeSnapshots,
            cancellationToken: cancellationToken);
    }

    public string CreateReadUrl(string reference)
    {
        if (!TryGetBlobName(reference, out var blobName))
            throw new InvalidOperationException("Tham chiếu minh chứng báo cáo không hợp lệ.");
        var blob = _blobs.GetBlobContainerClient(_options.ReportMediaContainer).GetBlobClient(blobName);
        if (!blob.CanGenerateSasUri)
            throw new InvalidOperationException("Azure Blob Storage chưa hỗ trợ tạo liên kết xem minh chứng an toàn.");
        var sas = new BlobSasBuilder
        {
            BlobContainerName = _options.ReportMediaContainer,
            BlobName = blobName,
            Resource = "b",
            ExpiresOn = DateTimeOffset.UtcNow.AddMinutes(Math.Clamp(_options.ReportMediaReadSasMinutes, 1, 60))
        };
        sas.SetPermissions(BlobSasPermissions.Read);
        return blob.GenerateSasUri(sas).ToString();
    }

    private static (string Extension, string ContentType) ValidateFile(IFormFile file)
    {
        if (file.Length == 0) throw new InvalidOperationException("Tệp minh chứng trống.");
        var extension = Path.GetExtension(file.FileName).ToLowerInvariant();
        using var stream = file.OpenReadStream();
        Span<byte> header = stackalloc byte[16];
        var length = stream.Read(header);
        var jpeg = length >= 3 && header[0] == 0xFF && header[1] == 0xD8 && header[2] == 0xFF;
        var png = length >= 8 && header[..8].SequenceEqual(new byte[] { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A });
        var webp = length >= 12 && header[..4].SequenceEqual("RIFF"u8) && header.Slice(8, 4).SequenceEqual("WEBP"u8);
        var mp4 = length >= 8 && header.Slice(4, 4).SequenceEqual("ftyp"u8);
        return extension switch
        {
            ".jpg" or ".jpeg" when jpeg && file.Length <= 5 * 1024 * 1024 => (".jpg", "image/jpeg"),
            ".png" when png && file.Length <= 5 * 1024 * 1024 => (".png", "image/png"),
            ".webp" when webp && file.Length <= 5 * 1024 * 1024 => (".webp", "image/webp"),
            ".mp4" when mp4 && file.Length <= 25 * 1024 * 1024 => (".mp4", "video/mp4"),
            _ => throw new InvalidOperationException("Minh chứng phải là JPG, PNG, WEBP tối đa 5 MB hoặc MP4 tối đa 25 MB.")
        };
    }

    private static bool TryGetBlobName(string reference, out string blobName)
    {
        blobName = string.Empty;
        if (!reference.StartsWith(ReferencePrefix, StringComparison.Ordinal)) return false;
        blobName = reference[ReferencePrefix.Length..];
        return blobName.Length > 0 && !blobName.Contains("..", StringComparison.Ordinal) &&
            !blobName.StartsWith('/') && !blobName.Contains('?');
    }
}
