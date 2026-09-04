using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;
    public interface ICaregiverAvailabilityRepository
    {
    Task<List<CaregiverAvailability>> GetByCaregiverProfileIdAsync(Guid caregiverProfileId);
    void AddRange(IEnumerable<CaregiverAvailability> items);
    void RemoveRange(IEnumerable<CaregiverAvailability> items);
    Task SaveChangesAsync();
}

