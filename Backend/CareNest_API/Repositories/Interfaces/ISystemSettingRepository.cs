using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface ISystemSettingRepository
{
    Task<List<SystemSetting>> GetAllAsync();
    Task<SystemSetting?> GetByKeyAsync(string key);
    void Add(SystemSetting setting);
    Task SaveChangesAsync();
}
