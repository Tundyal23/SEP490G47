using Microsoft.AspNetCore.Http;

namespace CareNest_API.Services.Interfaces;

public interface ICareTaskEvidenceStorageService
{
    Task<StoredCareTaskEvidence> UploadAsync(
        Guid contractId,
        Guid occurrenceId,
        IFormFile file,
        CancellationToken cancellationToken = default);

    Task DeleteIfManagedAsync(string? storageKey, CancellationToken cancellationToken = default);
    string? CreateReadUrl(string? storageKey);
}

public sealed record StoredCareTaskEvidence(
    string StorageKey,
    string FileName,
    string MimeType,
    long FileSizeBytes,
    byte MediaType);
