using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;
    public interface ICaregiverSkillRepository
    {
        Task<List<CaregiverSkill>> GetByCaregiverProfileIdAsync(Guid caregiverProfileId);
        void AddRange(IEnumerable<CaregiverSkill> skills);
        void RemoveRange(IEnumerable<CaregiverSkill> skills);
        Task SaveChangesAsync();
    }

