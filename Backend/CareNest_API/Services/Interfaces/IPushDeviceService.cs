using CareNest_API.DTOs.PushNotifications;

namespace CareNest_API.Services.Interfaces;

public interface IPushDeviceService
{
    Task RegisterAsync(Guid userId, RegisterPushDeviceRequest request, CancellationToken cancellationToken = default);
    Task UnregisterAsync(Guid userId, UnregisterPushDeviceRequest request, CancellationToken cancellationToken = default);
}
