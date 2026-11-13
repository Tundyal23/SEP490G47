namespace CareNest_API.Services.Interfaces;

public interface IAvatarUrlResolver
{
    string? Resolve(string? avatarReference);
}
