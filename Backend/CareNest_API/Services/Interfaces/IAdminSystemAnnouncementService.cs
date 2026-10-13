using CareNest_API.DTOs.Admin;

namespace CareNest_API.Services.Interfaces;

public interface IAdminSystemAnnouncementService
{
    Task<SystemAnnouncementListResponse> GetListAsync(SystemAnnouncementListQuery query);
    Task<SystemAnnouncementDetailResponse?> GetDetailAsync(Guid announcementId);
    Task<IReadOnlyList<string>> GetTargetRolesAsync();
    Task<(bool Success, int StatusCode, string Message, SystemAnnouncementDetailResponse? Data)> CreateAsync(
        Guid adminUserId,
        CreateSystemAnnouncementRequest? request);
    Task<(bool Success, int StatusCode, string Message, SystemAnnouncementDetailResponse? Data)> UpdateAsync(
        Guid adminUserId,
        Guid announcementId,
        UpdateSystemAnnouncementRequest? request);
    Task<(bool Success, int StatusCode, string Message)> UpdateStatusAsync(
        Guid adminUserId,
        Guid announcementId,
        UpdateSystemAnnouncementStatusRequest? request);
}
