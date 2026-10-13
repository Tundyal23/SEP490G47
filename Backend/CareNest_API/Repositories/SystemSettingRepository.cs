using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class SystemSettingRepository(CareNestDbContext db) : ISystemSettingRepository
{
    public Task<List<SystemSetting>> GetAllAsync() =>
        db.SystemSettings
            .AsNoTracking()
            .Where(setting => !setting.IsDeleted)
            .OrderBy(setting => setting.Key)
            .ToListAsync();

    public Task<SystemSetting?> GetByKeyAsync(string key) =>
        db.SystemSettings.FirstOrDefaultAsync(setting => !setting.IsDeleted && setting.Key == key);

    public void Add(SystemSetting setting) => db.SystemSettings.Add(setting);

    public Task SaveChangesAsync() => db.SaveChangesAsync();
}
