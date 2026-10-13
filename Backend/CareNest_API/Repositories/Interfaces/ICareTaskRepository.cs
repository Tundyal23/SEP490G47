using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface ICareTaskRepository
{
    Task<List<Contract>> GetFamilyContractsAsync(Guid familyUserId);
    Task<Contract?> GetContractForFamilyAsync(Guid contractId, Guid familyUserId);
    Task<ElderProfile?> GetElderForFamilyAsync(Guid elderProfileId, Guid familyUserId);
    Task<CareTaskTemplate?> GetTemplateForFamilyAsync(Guid templateId, Guid familyUserId);
    Task<CareTaskOccurrence?> GetOccurrenceForParticipantAsync(Guid occurrenceId, Guid userId);
    Task<List<CareTaskOccurrence>> GetFamilyOccurrencesAsync(Guid familyUserId, Guid contractId, DateTime fromUtc, DateTime toUtc);
    Task<List<CareTaskOccurrence>> GetCaregiverOccurrencesAsync(Guid caregiverUserId, DateTime fromUtc, DateTime toUtc);
    Task<List<CareTaskOccurrence>> GetOccurrencesNeedingReminderAsync(DateTime nowUtc);
    Task<List<CareTaskOccurrence>> GetOccurrencesNeedingStatusUpdateAsync(DateTime nowUtc);
    void AddTemplate(CareTaskTemplate template);
    void AddOccurrences(IEnumerable<CareTaskOccurrence> occurrences);
    void AddEvidence(CareTaskEvidence evidence);
    void AddHistory(CareTaskStatusHistory history);
    Task SaveChangesAsync();
}
