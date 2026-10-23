using CareNest_API.DTOs.Subcription;

namespace CareNest_API.Services.Interfaces;
    public interface ISubscriptionService
    {
    Task<List<SubscriptionPlanResponse>> getPlans();
    Task<SubscriptionContextResponse> getContext(Guid userId);
    Task<SubscriptionTransactionPageResponse> getTransactionPage(Guid userId, int page, int pageSize);
    Task<SubscriptionPlanResponse?> getPlanByCode(string code);
    Task<UserSubscriptionResponse?> getCurrentSubscription(Guid userId);
    Task<List<UserSubscriptionResponse>> getHistory(Guid userId);
    Task<List<SubscriptionTransactionResponse>> getTransactionHistory(Guid userId);
    Task<UserSubscriptionResponse> subscribe(Guid userId, SubscribeRequest request);
    Task<SubscriptionPaymentSessionResponse> createPayment(Guid userId, CreateSubscriptionPaymentRequest request);
    Task<SubscriptionPaymentStatusResponse> getPaymentStatus(Guid userId, Guid transactionId);
    Task<MarkSubscriptionTransferredResponse> markTransferred(Guid userId, Guid transactionId);
    Task<int> handleCassoWebhook(CassoWebhookRequest request);
    Task<int> handlePayOsWebhook(PayOsWebhookRequest request);
    Task<UserSubscriptionResponse> cancelCurrentSubscription(Guid userId);
    Task<SubscriptionBenefitResponse> getBenefitsForFamilyProfile(Guid familyProfileId);
    Task<SubscriptionBenefitResponse> getBenefitsForCaregiverProfile(Guid caregiverProfileId);
    Task<bool> hasActiveFamilySubscription(Guid familyProfileId);
    Task<AdminSubscriptionPlanListResponse> getAdminPlans(
        string? search,
        string? targetRole,
        bool? isActive,
        int page,
        int pageSize);

    Task<AdminSubscriptionPlanDetailResponse?> getAdminPlanDetail(Guid id);
    Task<AdminSubscriptionPlanDetailResponse> createAdminPlan(Guid adminUserId, AdminSubscriptionPlanUpsertRequest request);
    Task<AdminSubscriptionPlanDetailResponse> updateAdminPlan(Guid id, Guid adminUserId, AdminSubscriptionPlanUpsertRequest request);
    Task toggleAdminPlanStatus(Guid id, Guid adminUserId, bool isActive);


}
