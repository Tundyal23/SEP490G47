namespace CareNest_API.DTOs.Subcription;

public class SubscriptionContextResponse
{
    public string Role { get; set; } = "";
    public bool HasRequiredProfile { get; set; }
    public bool PaymentAvailable { get; set; }
    public string PaymentMethod { get; set; } = "PAYOS";
    public string CancellationEffect { get; set; } = "Immediate";
    public bool SupportsAutomaticRenewal { get; set; }
    public bool CanPurchase { get; set; }
    public string? PurchaseBlockedReason { get; set; }
    public SubscriptionBenefitResponse DefaultBenefits { get; set; } = new();
    public UserSubscriptionResponse? CurrentSubscription { get; set; }
    public List<SubscriptionPlanResponse> Plans { get; set; } = [];
    public bool HasUnmappedPlans { get; set; }
}

public class SubscriptionTransactionPageResponse
{
    public List<SubscriptionTransactionResponse> Items { get; set; } = [];
    public int Page { get; set; }
    public int PageSize { get; set; }
    public bool HasMore { get; set; }
}
