using CareNest_API.DTOs.Verification;

namespace CareNest_API.Services.Interfaces;

public interface IModeratorVerificationService
{
    Task<(List<ModeratorVerificationListItemResponse> Items, int TotalCount)> GetListAsync(
        int? status, int? requestType, string? search, int page, int pageSize);
    Task<ModeratorVerificationDetailResponse> GetDetailAsync(Guid requestId);
    Task ApproveAsync(Guid moderatorUserId, Guid requestId);
    Task RejectAsync(Guid moderatorUserId, Guid requestId, RejectVerificationRequest request);
}
