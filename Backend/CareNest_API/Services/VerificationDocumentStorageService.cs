using Azure.Storage.Blobs;
using Azure.Storage.Blobs.Models;
using Azure.Storage.Sas;
using CareNest_API.Enums;
using CareNest_API.Options;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.Options;

namespace CareNest_API.Services;

public sealed class VerificationDocumentStorageService : IVerificationDocumentStorageService
{
    private const string ReferencePrefix = "blob://verification-documents/";
    private const long MaxIdentityImageSize = 5 * 1024 * 1024;
    private const long MaxCertificateSize = 10 * 1024 * 1024;
    private readonly IServiceProvider _services;
    private BlobServiceClient Client => _services.GetRequiredService<BlobServiceClient>();
    private readonly AzureBlobOptions _options;

    public VerificationDocumentStorageService(IServiceProvider services, IOptions<AzureBlobOptions> options)
    {
        _services = services;
        _options = options.Value;
    }

    public async Task<StoredVerificationDocument> UploadAsync(
        Guid caregiverProfileId,
        Guid verificationRequestId,
        int documentType,
        IFormFile file,
        CancellationToken cancellationToken = default)
    {
        var type = ParseDocumentType(documentType);
        var extension = ValidateFile(type, file);
        var container = Client.GetBlobContainerClient(_options.VerificationDocumentContainer);
        await container.CreateIfNotExistsAsync(PublicAccessType.None, cancellationToken: cancellationToken);

        var blobName = $"{caregiverProfileId:N}/{verificationRequestId:N}/{type}/{Guid.NewGuid():N}{extension}";
        var blob = container.GetBlobClient(blobName);
        await using var stream = file.OpenReadStream();
        await blob.UploadAsync(stream, new BlobUploadOptions
        {
            HttpHeaders = new BlobHttpHeaders
            {
                ContentType = GetContentType(extension),
                CacheControl = "private, max-age=900"
            },
            Metadata = new Dictionary<string, string>
            {
                ["caregiverProfileId"] = caregiverProfileId.ToString("N"),
                ["verificationRequestId"] = verificationRequestId.ToString("N"),
                ["documentType"] = ((int)type).ToString()
            }
        }, cancellationToken);

        return new StoredVerificationDocument(
            $"{ReferencePrefix}{blobName}",
            Path.GetFileName(file.FileName),
            checked((int)file.Length));
    }

    public async Task DeleteIfManagedAsync(string? documentReference, CancellationToken cancellationToken = default)
    {
        if (!TryGetBlobName(documentReference, out var blobName))
            return;

        var container = Client.GetBlobContainerClient(_options.VerificationDocumentContainer);
        await container.GetBlobClient(blobName).DeleteIfExistsAsync(DeleteSnapshotsOption.IncludeSnapshots, cancellationToken: cancellationToken);
    }

    public string? CreateReadUrl(string? documentReference)
    {
        if (!TryGetBlobName(documentReference, out var blobName))
            return null; // Never expose legacy public links for sensitive documents.

        var blob = Client
            .GetBlobContainerClient(_options.VerificationDocumentContainer)
            .GetBlobClient(blobName);
        if (!blob.CanGenerateSasUri)
            throw new InvalidOperationException("Azure Blob Storage is not configured to generate secure verification document links.");

        var sas = new BlobSasBuilder
        {
            BlobContainerName = _options.VerificationDocumentContainer,
            BlobName = blobName,
            Resource = "b",
            ExpiresOn = DateTimeOffset.UtcNow.AddMinutes(Math.Clamp(_options.VerificationDocumentReadSasMinutes, 1, 60))
        };
        sas.SetPermissions(BlobSasPermissions.Read);
        return blob.GenerateSasUri(sas).ToString();
    }

    private static VerificationDocumentType ParseDocumentType(int documentType)
    {
        if (!Enum.IsDefined(typeof(VerificationDocumentType), documentType))
            throw new InvalidOperationException("Loại tài liệu xác minh không hợp lệ.");
        return (VerificationDocumentType)documentType;
    }

    private static string ValidateFile(VerificationDocumentType documentType, IFormFile file)
    {
        if (file.Length <= 0)
            throw new InvalidOperationException("Vui lòng chọn tài liệu cần tải lên.");

        var extension = Path.GetExtension(file.FileName).ToLowerInvariant();
        var isCertificate = documentType is VerificationDocumentType.Certificate or VerificationDocumentType.HealthCertificate;
        var allowedExtensions = isCertificate
            ? new[] { ".jpg", ".jpeg", ".png", ".pdf" }
            : new[] { ".jpg", ".jpeg", ".png" };

        if (!allowedExtensions.Contains(extension))
            throw new InvalidOperationException(isCertificate
                ? "Chứng chỉ và giấy khám sức khỏe chỉ chấp nhận JPG, JPEG, PNG hoặc PDF."
                : "Tài liệu định danh chỉ chấp nhận JPG, JPEG hoặc PNG.");

        if (file.Length > (isCertificate ? MaxCertificateSize : MaxIdentityImageSize))
            throw new InvalidOperationException(isCertificate
                ? "Chứng chỉ và giấy khám sức khỏe không được vượt quá 10 MB."
                : "Tài liệu định danh không được vượt quá 5 MB.");

        using var stream = file.OpenReadStream();
        Span<byte> header = stackalloc byte[8];
        var bytesRead = stream.Read(header);
        var isJpeg = bytesRead >= 3 && header[0] == 0xFF && header[1] == 0xD8 && header[2] == 0xFF;
        var isPng = bytesRead == 8 && header.SequenceEqual(new byte[] { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A });
        var isPdf = bytesRead >= 4 && header[..4].SequenceEqual("%PDF"u8);

        var valid = extension is ".jpg" or ".jpeg" ? isJpeg : extension == ".png" ? isPng : isPdf;
        if (!valid)
            throw new InvalidOperationException("Nội dung file không khớp với định dạng đã chọn.");

        return extension == ".jpeg" ? ".jpg" : extension;
    }

    private static string GetContentType(string extension) => extension switch
    {
        ".jpg" => "image/jpeg",
        ".png" => "image/png",
        ".pdf" => "application/pdf",
        _ => "application/octet-stream"
    };

    private static bool TryGetBlobName(string? documentReference, out string blobName)
    {
        blobName = string.Empty;
        if (string.IsNullOrWhiteSpace(documentReference) ||
            !documentReference.StartsWith(ReferencePrefix, StringComparison.Ordinal))
        {
            return false;
        }

        blobName = documentReference[ReferencePrefix.Length..];
        return !string.IsNullOrWhiteSpace(blobName) &&
               !blobName.Contains("..", StringComparison.Ordinal) &&
               !blobName.StartsWith("/", StringComparison.Ordinal);
    }
}
