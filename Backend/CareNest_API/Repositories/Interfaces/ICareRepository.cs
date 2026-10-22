using CareNest_API.DTOs.Search;
using CareNest_API.DTOs.CareRequest;
using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;
    public interface ICareRepository
    {
    Task<List<CareRequest>> searchCareRequests(
        SearchCareRequest filters,
        Guid? currentUserId = null,
        bool canSeeCaregiverOnlyCares = false);

    Task<List<CareRequest>> searchByTitle(string? title);
    Task<List<CareRequest>> getListRequests(Guid familyProfileId);
    Task<CareRequest?> viewDetailRequest(Guid id);
    Task<bool> CareRequestExistsForFamilyAsync(Guid careId, Guid familyProfileId);
    Task<FamilyProfile?> getFamilyProfileSnapshot(Guid familyProfileId);
    Task<List<Skill>> getSkillsByNames(IEnumerable<string> names);
    Task<List<Skill>> getActiveSkills();
    Task<List<Skill>> GetActiveSkillsByIdsAsync(IEnumerable<Guid> skillIds);
    void addSkills(IEnumerable<Skill> skills);
    Task<CareRequest> createCareRequest(CareRequest care);
    Task CreateFamilyCareRequestAsync(CareRequest care);
    Task SaveFamilyCareRequestAsync();
    Task ReplaceFamilyCareRequestDetailsAsync(
        CareRequest careRequest,
        IEnumerable<CareRequirement> requirements,
        IEnumerable<CareScheduleRequirement> schedules);
    Task updateCareRequest(CareRequest care);
    Task deleteCareRequest(CareRequest care);
    Task<CareRequest?> GetFamilyCareRequestAsync(Guid careRequestId, Guid familyProfileId);
    Task<CaregiverProfile?> GetCaregiverProfileForDiscoveryAsync(Guid userId);
    Task<(List<CareRequest> Items, int TotalCount)> GetDiscoverableCareRequestsAsync(
        CaregiverCareRequestDiscoveryQuery query,
        Guid? caregiverProfileId,
        Guid currentUserId);
    Task<CareRequest?> GetDiscoverableCareRequestDetailAsync(
        Guid careRequestId,
        Guid? caregiverProfileId,
        Guid currentUserId);
    Task<CaregiverCareRequestFilterOptionsResponse> GetCaregiverCareRequestFilterOptionsAsync();

    void removeRequirements(IEnumerable<CareRequirement> reqs);
    void addRequirements(IEnumerable<CareRequirement> reqs);
    void removeScheduleRequirements(IEnumerable<CareScheduleRequirement> reqs);
    Task<int> countCareRequestsInCurrentMonth(Guid familyProfileId);
    Task<int> countActiveCareRequests(Guid familyProfileId);

    Task<List<CareRequest>> GetApprovedPublicCareMissingExpiryAsync();
    Task<List<CareRequest>> hideExpiredRequests();

    Task<(List<CareRequest> Items, int TotalCount)> GetModeratorCareRequestsAsync(
       int? status,
       int? moderationStatus,
       string? search,
       int page,
       int pageSize);
    Task<(List<CareRequest> Items, int TotalCount)> ModeratorViewCareListAsync(
       int? status,
       int? moderationStatus,
       string? search,
       int page,
       int pageSize);
    Task<CareRequest?> ModeratorViewCareDetailAsync(Guid careId);

    Task SaveModeratedCareRequestAsync(CareRequest care);
    Task SaveChangesAsync();
    Task saveChanges();
    Task<List<CareRequest>> GetCaresForCoordinateBackfillAsync(
       DateTime? createdBeforeUtc,
       int maxItems);
}

