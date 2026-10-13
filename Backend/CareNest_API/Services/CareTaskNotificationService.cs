using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CareTaskNotificationService : BackgroundService
{
    private static readonly TimeSpan Interval = TimeSpan.FromMinutes(1);
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly ILogger<CareTaskNotificationService> _logger;

    public CareTaskNotificationService(IServiceScopeFactory scopeFactory, ILogger<CareTaskNotificationService> logger)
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
                var count = await service.SendDueRemindersAsync(stoppingToken);
                if (count > 0) _logger.LogInformation("CareTaskNotificationService sent {Count} reminder(s).", count);
            }
            catch (Exception exception)
            {
                _logger.LogError(exception, "CareTaskNotificationService failed.");
            }
            await Task.Delay(Interval, stoppingToken);
        }
    }
}
