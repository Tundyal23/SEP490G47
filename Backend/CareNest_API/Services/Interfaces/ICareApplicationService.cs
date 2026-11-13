using CareNest_API.DTOs.CareApplication;

namespace CareNest_API.Services.Interfaces;

public interface ICareApplicationService
{
    Task<ApplyCareRequestResult> ApplyAsync(Guid userId, Guid careRequestId);
    Task<CaregiverApplicationListResponse?> GetMyApplicationsAsync(Guid userId, int page, int pageSize);
    Task<CaregiverApplicationListResponse?> GetMyApplicationHistoryAsync(Guid userId, CaregiverApplicationHistoryQuery query);
    Task<(bool IsSuccess, string? ErrorCode, string? Message)> WithdrawAsync(Guid userId, Guid applicationId);
    Task<(string? ErrorCode, string? Message, FamilyCareApplicationsResponse? Data)> GetForFamilyAsync(Guid userId, Guid careRequestId, int? status);
    Task<CaregiverApplicationRelationshipResponse?> GetFamilyRelationshipAsync(Guid userId, Guid caregiverUserId);
    Task<ReviewCareApplicationResult> ReviewAsync(Guid userId, Guid applicationId, ReviewCareApplicationRequest? request);
}
