using Azure.Storage;
using Azure.Storage.Blobs;
using Azure.Storage.Blobs.Models;
using Azure.Storage.Sas;
using CareNest_API.Options;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.Options;

namespace CareNest_API.Services;

public sealed class AzureBlobStorageService : IAzureBlobStorageService
{
    private const string AvatarReferencePrefix = "blob://avatars/";
    private const long MaxAvatarSizeBytes = 5 * 1024 * 1024;
    private readonly BlobServiceClient _blobServiceClient;
    private readonly AzureBlobOptions _options;

    public AzureBlobStorageService(
        BlobServiceClient blobServiceClient,
        IOptions<AzureBlobOptions> options)
    {
        _blobServiceClient = blobServiceClient;
        _options = options.Value;
    }

    public async Task<string> UploadAvatarAsync(Guid userId, IFormFile file, CancellationToken cancellationToken = default)
    {
        var extension = ValidateAvatar(file);
        var container = _blobServiceClient.GetBlobContainerClient(_options.AvatarContainer);
        await container.CreateIfNotExistsAsync(PublicAccessType.None, cancellationToken: cancellationToken);

        var blobName = $"{userId:N}/{Guid.NewGuid():N}{extension}";
        var blob = container.GetBlobClient(blobName);
        var contentType = extension == ".png" ? "image/png" : "image/jpeg";

        await using var stream = file.OpenReadStream();
        await blob.UploadAsync(
            stream,
            new BlobUploadOptions
            {
                HttpHeaders = new BlobHttpHeaders
                {
                    ContentType = contentType,
                    CacheControl = "private, max-age=900"
                },
                Metadata = new Dictionary<string, string>
                {
                    ["ownerUserId"] = userId.ToString("N"),
                    ["purpose"] = "avatar"
                }
            },
            cancellationToken);

        return $"{AvatarReferencePrefix}{blobName}";
    }

    public async Task DeleteAvatarIfManagedAsync(string? avatarReference, CancellationToken cancellationToken = default)
    {
        if (!TryGetBlobName(avatarReference, out var blobName))
            return;

        var container = _blobServiceClient.GetBlobContainerClient(_options.AvatarContainer);
        await container.GetBlobClient(blobName).DeleteIfExistsAsync(
            DeleteSnapshotsOption.IncludeSnapshots,
            cancellationToken: cancellationToken);
    }

    public string? CreateAvatarReadUrl(string? avatarReference)
    {
        if (!TryGetBlobName(avatarReference, out var blobName))
            return avatarReference;

        var container = _blobServiceClient.GetBlobContainerClient(_options.AvatarContainer);
        var blob = container.GetBlobClient(blobName);

        if (!blob.CanGenerateSasUri)
            throw new InvalidOperationException("Azure Blob Storage is not configured to generate secure avatar links.");

        var expiresOn = DateTimeOffset.UtcNow.AddMinutes(Math.Clamp(_options.AvatarReadSasMinutes, 1, 60));
        var sas = new BlobSasBuilder
        {
            BlobContainerName = _options.AvatarContainer,
            BlobName = blobName,
            Resource = "b",
            ExpiresOn = expiresOn
        };
        sas.SetPermissions(BlobSasPermissions.Read);

        return blob.GenerateSasUri(sas).ToString();
    }

    private static bool TryGetBlobName(string? avatarReference, out string blobName)
    {
        blobName = string.Empty;
        if (string.IsNullOrWhiteSpace(avatarReference) ||
            !avatarReference.StartsWith(AvatarReferencePrefix, StringComparison.Ordinal))
        {
            return false;
        }

        blobName = avatarReference[AvatarReferencePrefix.Length..];
        return !string.IsNullOrWhiteSpace(blobName) &&
               !blobName.Contains("..", StringComparison.Ordinal) &&
               !blobName.StartsWith("/", StringComparison.Ordinal);
    }

    private static string ValidateAvatar(IFormFile file)
    {
        if (file.Length <= 0)
            throw new InvalidOperationException("Vui lòng chọn file ảnh.");
        if (file.Length > MaxAvatarSizeBytes)
            throw new InvalidOperationException("Ảnh đại diện không được vượt quá 5 MB.");

        var extension = Path.GetExtension(file.FileName).ToLowerInvariant();
        var expectedContentType = extension switch
        {
            ".jpg" or ".jpeg" => "image/jpeg",
            ".png" => "image/png",
            _ => throw new InvalidOperationException("Chỉ chấp nhận ảnh JPG, JPEG hoặc PNG.")
        };

        if (!string.Equals(file.ContentType, expectedContentType, StringComparison.OrdinalIgnoreCase))
            throw new InvalidOperationException("Loại nội dung của file ảnh không hợp lệ.");

        using var stream = file.OpenReadStream();
        Span<byte> header = stackalloc byte[8];
        var bytesRead = stream.Read(header);
        var isJpeg = bytesRead >= 3 && header[0] == 0xFF && header[1] == 0xD8 && header[2] == 0xFF;
        var isPng = bytesRead == 8 && header.SequenceEqual(new byte[] { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A });

        if ((expectedContentType == "image/jpeg" && !isJpeg) ||
            (expectedContentType == "image/png" && !isPng))
        {
            throw new InvalidOperationException("Nội dung file không khớp với định dạng ảnh đã chọn.");
        }

        return extension == ".jpeg" ? ".jpg" : extension;
    }
}
