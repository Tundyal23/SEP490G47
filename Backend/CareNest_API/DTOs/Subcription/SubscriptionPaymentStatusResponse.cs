namespace CareNest_API.DTOs.Subcription;
    public class SubscriptionPaymentStatusResponse
    {
        public Guid TransactionId { get; set; }
        public decimal Amount { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? CompletedAt { get; set; }
        public UserSubscriptionResponse? Subscription { get; set; }
        public int TransactionStatus { get; set; }
        public string TransactionStatusLabel { get; set; } = "";
        public string PlanName { get; set; } = "";
        public bool SubscriptionActivated { get; set; }
        public string? CheckoutUrl { get; set; }
    }
