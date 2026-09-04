using CareNest_API.DTOs.Profile;
using CareNest_API.Models;

namespace CareNest_API.Services.Interfaces;
    public interface IOnboardingService
    {

        Task<OnboardingStatusDto> GetStatusAsync(Guid userId);
        Task<List<SkillSelectionDto>> GetAllSkillsAsync();
        Task<CaregiverProfile> UpdateCaregiverProfileAsync(Guid userId, UpdateCaregiverProfileRequest request);
        Task UpdateCaregiverSkillsAsync(Guid userId, UpdateCaregiverSkillsRequest request);
        Task UpdateCaregiverAvailabilityAsync(Guid userId, UpdateCaregiverAvailabilityRequest request);
}

