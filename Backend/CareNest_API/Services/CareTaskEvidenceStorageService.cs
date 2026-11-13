using Azure.Storage.Blobs;
using Azure.Storage.Blobs.Models;
using Azure.Storage.Sas;
using CareNest_API.Enums;
using CareNest_API.Options;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.Options;

namespace CareNest_API.Services;

public sealed class CareTaskEvidenceStorageService : ICareTaskEvidenceStorageService
{
    private const string ReferencePrefix = "blob://care-task-evidence/";
    private const long MaxImageSize = 5 * 1024 * 1024;
    private const long MaxVideoSize = 25 * 1024 * 1024;
    private readonly BlobServiceClient _blobServiceClient;
    private readonly AzureBlobOptions _options;

    public CareTaskEvidenceStorageService(BlobServiceClient blobServiceClient, IOptions<AzureBlobOptions> options)
    {
        _blobServiceClient = blobServiceClient;
        _options = options.Value;
    }

    public async Task<StoredCareTaskEvidence> UploadAsync(
        Guid contractId,
        Guid occurrenceId,
        IFormFile file,
        CancellationToken cancellationToken = default)
    {
        var (extension, mimeType, mediaType) = ValidateFile(file);
        var container = _blobServiceClient.GetBlobContainerClient(_options.CareTaskEvidenceContainer);
        await container.CreateIfNotExistsAsync(PublicAccessType.None, cancellationToken: cancellationToken);

        var blobName = $"contract/{contractId:N}/tasks/{occurrenceId:N}/{Guid.NewGuid():N}{extension}";
        var blob = container.GetBlobClient(blobName);
        await using var stream = file.OpenReadStream();
        await blob.UploadAsync(stream, new BlobUploadOptions
        {
            HttpHeaders = new BlobHttpHeaders { ContentType = mimeType, CacheControl = "private, max-age=900" },
            Metadata = new Dictionary<string, string>
            {
                ["contractId"] = contractId.ToString("N"),
                ["occurrenceId"] = occurrenceId.ToString("N"),
                ["mediaType"] = mediaType.ToString()
            }
        }, cancellationToken);

        return new StoredCareTaskEvidence(
            $"{ReferencePrefix}{blobName}",
            Path.GetFileName(file.FileName),
            mimeType,
            file.Length,
            (byte)mediaType);
    }

    public async Task DeleteIfManagedAsync(string? storageKey, CancellationToken cancellationToken = default)
    {
        if (!TryGetBlobName(storageKey, out var blobName)) return;
        var container = _blobServiceClient.GetBlobContainerClient(_options.CareTaskEvidenceContainer);
        await container.GetBlobClient(blobName)
            .DeleteIfExistsAsync(DeleteSnapshotsOption.IncludeSnapshots, cancellationToken: cancellationToken);
    }

    public string? CreateReadUrl(string? storageKey)
    {
        if (!TryGetBlobName(storageKey, out var blobName)) return storageKey;

        var blob = _blobServiceClient.GetBlobContainerClient(_options.CareTaskEvidenceContainer).GetBlobClient(blobName);
        if (!blob.CanGenerateSasUri)
            throw new InvalidOperationException("Azure Blob Storage is not configured to generate secure care-task evidence links.");

        var sas = new BlobSasBuilder
        {
            BlobContainerName = _options.CareTaskEvidenceContainer,
            BlobName = blobName,
            Resource = "b",
            ExpiresOn = DateTimeOffset.UtcNow.AddMinutes(Math.Clamp(_options.CareTaskEvidenceReadSasMinutes, 1, 60))
        };
        sas.SetPermissions(BlobSasPermissions.Read);
        return blob.GenerateSasUri(sas).ToString();
    }

    private static (string Extension, string MimeType, CareTaskEvidenceMediaType MediaType) ValidateFile(IFormFile file)
    {
        if (file == null || file.Length <= 0)
            throw new InvalidOperationException("Vui lòng chọn ảnh hoặc video minh chứng.");

        var extension = Path.GetExtension(file.FileName).ToLowerInvariant();
        using var stream = file.OpenReadStream();
        Span<byte> header = stackalloc byte[16];
        var bytesRead = stream.Read(header);
        var isJpeg = bytesRead >= 3 && header[0] == 0xFF && header[1] == 0xD8 && header[2] == 0xFF;
        var isPng = bytesRead >= 8 && header[..8].SequenceEqual(new byte[] { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A });
        var isWebp = bytesRead >= 12 && header[..4].SequenceEqual("RIFF"u8) && header.Slice(8, 4).SequenceEqual("WEBP"u8);
        var isMp4 = bytesRead >= 8 && header.Slice(4, 4).SequenceEqual("ftyp"u8);

        return extension switch
        {
            ".jpg" or ".jpeg" when isJpeg && file.Length <= MaxImageSize => (".jpg", "image/jpeg", CareTaskEvidenceMediaType.Image),
            ".png" when isPng && file.Length <= MaxImageSize => (".png", "image/png", CareTaskEvidenceMediaType.Image),
            ".webp" when isWebp && file.Length <= MaxImageSize => (".webp", "image/webp", CareTaskEvidenceMediaType.Image),
            ".mp4" when isMp4 && file.Length <= MaxVideoSize => (".mp4", "video/mp4", CareTaskEvidenceMediaType.Video),
            ".jpg" or ".jpeg" or ".png" or ".webp" => throw new InvalidOperationException("Ảnh minh chứng phải đúng định dạng JPG, PNG hoặc WEBP và không vượt quá 5 MB."),
            ".mp4" => throw new InvalidOperationException("Video minh chứng phải đúng định dạng MP4 và không vượt quá 25 MB."),
            _ => throw new InvalidOperationException("Minh chứng chỉ chấp nhận ảnh JPG, PNG, WEBP hoặc video MP4.")
        };
    }

    private static bool TryGetBlobName(string? storageKey, out string blobName)
    {
        blobName = string.Empty;
        if (string.IsNullOrWhiteSpace(storageKey) || !storageKey.StartsWith(ReferencePrefix, StringComparison.Ordinal))
            return false;

        blobName = storageKey[ReferencePrefix.Length..];
        return !string.IsNullOrWhiteSpace(blobName) && !blobName.Contains("..", StringComparison.Ordinal) && !blobName.StartsWith('/');
    }
}
