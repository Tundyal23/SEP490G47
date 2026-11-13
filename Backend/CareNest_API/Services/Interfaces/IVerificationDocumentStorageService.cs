using Microsoft.AspNetCore.Http;

namespace CareNest_API.Services.Interfaces;

public interface IVerificationDocumentStorageService
{
    Task<StoredVerificationDocument> UploadAsync(
        Guid caregiverProfileId,
        Guid verificationRequestId,
        int documentType,
        IFormFile file,
        CancellationToken cancellationToken = default);

    Task DeleteIfManagedAsync(string? documentReference, CancellationToken cancellationToken = default);
    string? CreateReadUrl(string? documentReference);
}

public sealed record StoredVerificationDocument(string Reference, string FileName, int FileSize);
