namespace CareNest_API.Services.Interfaces;

public interface IReportMediaStorageService
{
    Task<StoredReportMedia> UploadAsync(Guid reporterUserId, IFormFile file, CancellationToken cancellationToken);
    Task DeleteIfManagedAsync(string reference, CancellationToken cancellationToken);
    string CreateReadUrl(string reference);
}

public sealed record StoredReportMedia(string Reference, string ContentType);
