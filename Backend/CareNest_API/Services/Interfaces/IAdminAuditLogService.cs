using CareNest_API.DTOs.Admin;

namespace CareNest_API.Services.Interfaces;

public interface IAdminAuditLogService
{
    Task<AdminAuditLogListResponse> GetListAsync(AdminAuditLogQuery query);
    Task<AdminAuditLogDetailResponse> GetDetailAsync(Guid id);
    Task<AdminAuditLogFilterOptionsResponse> GetFilterOptionsAsync();
}
