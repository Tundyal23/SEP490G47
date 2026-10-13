using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class SystemConfigurationProvider(IConfiguration configuration) : ISystemConfigurationProvider
{
    private string? Read(string key) => configuration[key.Replace('.', ':')];

    public int GetInt(string key, int fallback) =>
        int.TryParse(Read(key), out var value) ? value : fallback;

    public bool GetBool(string key, bool fallback) =>
        bool.TryParse(Read(key), out var value) ? value : fallback;

    public string GetString(string key, string fallback) =>
        Read(key) is { Length: > 0 } value ? value : fallback;

    public void Set(string key, string value) =>
        throw new NotSupportedException("System settings are managed through deployment configuration.");

    public Task RefreshAsync(CancellationToken cancellationToken = default) => Task.CompletedTask;
}
