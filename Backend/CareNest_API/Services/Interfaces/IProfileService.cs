using CareNest_API.DTOs.Profile;
using CareNest_API.Models;

namespace CareNest_API.Services.Interfaces;
    public interface IProfileService
    {
    Task<string> UploadAvatarAsync(Guid userId, IFormFile file);
    Task<PersonalProfileDto> GetPersonalProfileAsync(Guid userId);
    Task<PersonalProfileDto> GetPublicProfileAsync(Guid? requesterUserId, Guid targetUserId);
    Task<PersonalProfileDto> UpdatePersonalInfoAsync(Guid userId, UpdatePersonalInfoRequest request);
    Task AddCaregiverCertificateAsync(Guid userId, CreateCaregiverCertificateRequest request);
    Task<List<ElderProfileDto>> GetElderProfilesAsync(Guid userId);
    Task<ElderProfileDto> CreateElderProfileAsync(Guid userId, CreateElderProfileRequest request);
    Task<ElderProfileDto> UpdateElderProfileAsync(Guid userId, Guid elderId, UpdateElderProfileRequest request);

    Task DeleteElderProfileAsync(Guid userId, Guid elderId);

    Task<FamilyProfile?> GetFamilyProfileByUserIdAsync(Guid userId);

    Task<Guid?> GetFamilyProfileIdByUserIdAsync(Guid userId);
    Task UpdateFamilyOnboardingProfileAsync(Guid userId, UpdateFamilyProfileRequest request);



}

