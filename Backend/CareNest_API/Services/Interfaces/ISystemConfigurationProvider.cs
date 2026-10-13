namespace CareNest_API.Services.Interfaces;

public interface ISystemConfigurationProvider
{
    int GetInt(string key, int fallback);
    bool GetBool(string key, bool fallback);
    string GetString(string key, string fallback);
    void Set(string key, string value);
    Task RefreshAsync(CancellationToken cancellationToken = default);
}
