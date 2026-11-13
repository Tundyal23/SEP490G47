namespace CareNest_API.Services.Interfaces;

public sealed record PushNotificationMessage(
    string Title,
    string Body,
    IReadOnlyDictionary<string, string>? Data = null);

public interface IPushNotificationService
{
    Task SendToUserAsync(
        Guid userId,
        PushNotificationMessage notification,
        CancellationToken cancellationToken = default);
}
