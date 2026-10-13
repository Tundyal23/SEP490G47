using Microsoft.AspNetCore.Http;

namespace CareNest_API.Services.Interfaces;

public interface IAzureBlobStorageService
{
    Task<string> UploadAvatarAsync(Guid userId, IFormFile file, CancellationToken cancellationToken = default);
    Task DeleteAvatarIfManagedAsync(string? avatarReference, CancellationToken cancellationToken = default);
    string? CreateAvatarReadUrl(string? avatarReference);
}
