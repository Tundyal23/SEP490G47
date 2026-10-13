using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CareTaskStatusUpdateService : BackgroundService
{
    private static readonly TimeSpan Interval = TimeSpan.FromMinutes(5);
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly ILogger<CareTaskStatusUpdateService> _logger;

    public CareTaskStatusUpdateService(IServiceScopeFactory scopeFactory, ILogger<CareTaskStatusUpdateService> logger)
    {
        _scopeFactory = scopeFactory;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                using var scope = _scopeFactory.CreateScope();
                var service = scope.ServiceProvider.GetRequiredService<ICareTaskService>();
                var count = await service.UpdateOccurrenceStatusesAsync(stoppingToken);
                if (count > 0) _logger.LogInformation("CareTaskStatusUpdateService updated {Count} task occurrence(s).", count);
            }
            catch (Exception exception)
            {
                _logger.LogError(exception, "CareTaskStatusUpdateService failed.");
            }
            await Task.Delay(Interval, stoppingToken);
        }
    }
}
