using CareNest_API.DTOs.CareTask;

namespace CareNest_API.Services.Interfaces;

public interface ICareTaskService
{
    Task<List<CareTaskContractResponse>> GetFamilyContractsAsync(Guid familyUserId);
    Task<CareTaskTemplateResponse> GetTemplateAsync(Guid familyUserId, Guid templateId);
    Task<CareTaskTemplateResponse> CreateTemplateAsync(Guid familyUserId, CreateCareTaskTemplateRequest request);
    Task<CareTaskTemplateResponse> UpdateTemplateAsync(Guid familyUserId, Guid templateId, UpdateCareTaskTemplateRequest request);
    Task DeleteTemplateAsync(Guid familyUserId, Guid templateId);
    Task<List<CareTaskOccurrenceResponse>> GetFamilyOccurrencesAsync(Guid familyUserId, Guid contractId, DateOnly date);
    Task<List<CareTaskOccurrenceResponse>> GetCaregiverOccurrencesAsync(Guid caregiverUserId, DateOnly fromDate, DateOnly toDate);
    Task<CareTaskOccurrenceResponse> GetOccurrenceAsync(Guid userId, Guid occurrenceId);
    Task<CareTaskOccurrenceResponse> CompleteOccurrenceAsync(Guid caregiverUserId, Guid occurrenceId, CompleteCareTaskOccurrenceRequest request);
    Task<CareTaskEvidenceResponse> UploadEvidenceAsync(Guid caregiverUserId, Guid occurrenceId, UploadCareTaskEvidenceRequest request, CancellationToken cancellationToken = default);
    Task DeleteEvidenceAsync(Guid caregiverUserId, Guid occurrenceId, Guid evidenceId, CancellationToken cancellationToken = default);
    Task<int> SendDueRemindersAsync(CancellationToken cancellationToken = default);
    Task<int> UpdateOccurrenceStatusesAsync(CancellationToken cancellationToken = default);
}
