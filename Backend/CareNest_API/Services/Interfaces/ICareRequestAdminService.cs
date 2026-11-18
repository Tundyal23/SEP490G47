using CareNest_API.DTOs.CareRequest;

namespace CareNest_API.Services.Interfaces;

public interface ICareRequestAdminService
{
    Task<(IReadOnlyList<ModeratorCareRequestResponse> Items, int TotalCount)> GetListAsync(
        int? status, int? moderationStatus, string? search, int page, int pageSize);
    Task<ModeratorCareRequestResponse> GetDetailAsync(Guid careRequestId);
    Task ReviewAsync(Guid careRequestId, Guid moderatorUserId, ModerateCareRequestRequest request);
    Task RestrictReportedAsync(Guid careRequestId, Guid moderatorUserId, RestrictReportedCareRequestRequest request);
    Task DeactivateAsync(Guid careRequestId, Guid moderatorUserId);
    Task<BackfillCareCoordinatesResult> BackfillCoordinatesAsync(
        BackfillCareCoordinatesRequest request, Guid actorUserId, CancellationToken cancellationToken);
}
