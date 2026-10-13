using CareNest_API.DTOs.Moderation;

namespace CareNest_API.Services.Interfaces;

public interface IModerationHistoryService
{
    Task<ModerationHistoryListResponse> GetListAsync(ModerationHistoryQuery query);
    Task<ModerationHistoryDetailResponse> GetDetailAsync(Guid id);
}
