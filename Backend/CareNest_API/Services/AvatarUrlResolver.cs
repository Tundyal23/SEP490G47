using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class AvatarUrlResolver : IAvatarUrlResolver
{
    private readonly IAzureBlobStorageService _blobStorageService;

    public AvatarUrlResolver(IAzureBlobStorageService blobStorageService)
    {
        _blobStorageService = blobStorageService;
    }

    public string? Resolve(string? avatarReference) =>
        _blobStorageService.CreateAvatarReadUrl(avatarReference);
}
