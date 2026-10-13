using CareNest_API.DTOs.Subcription;

namespace CareNest_API.Services.Interfaces;

public interface IManagerSubscriptionPlanService
{
    Task<ManagerSubscriptionPlanListResponse> GetPlansAsync(ManagerSubscriptionPlanListQuery query);
    Task<ManagerSubscriptionPlanDetailResponse?> GetPlanDetailAsync(Guid id);
    Task<ManagerSubscriptionPlanDetailResponse> CreatePlanAsync(Guid managerUserId, ManagerSubscriptionPlanUpsertRequest request);
    Task<ManagerSubscriptionPlanDetailResponse> UpdatePlanAsync(Guid id, Guid managerUserId, ManagerSubscriptionPlanUpsertRequest request);
    Task<ManagerSubscriptionPlanDetailResponse> UpdatePlanStatusAsync(Guid id, Guid managerUserId, bool isActive);
    Task<IReadOnlyList<ManagerSubscriptionPlanListItemResponse>> UpdateDisplayOrderAsync(Guid managerUserId, ManagerSubscriptionPlanDisplayOrderRequest request);
}
