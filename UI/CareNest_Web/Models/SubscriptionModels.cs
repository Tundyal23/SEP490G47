namespace CareNest_Web.Models;

public sealed class SubscriptionPlan
{
    public Guid Id { get; set; }
    public string Code { get; set; } = "";
    public string TargetRole { get; set; } = "";
    public string Name { get; set; } = "";
    public string? Description { get; set; }
    public decimal Price { get; set; }
    public int DurationDays { get; set; }
    public List<string> Features { get; set; } = [];
}

public sealed class SubscriptionCurrent
{
    public Guid Id { get; set; }
    public string StatusLabel { get; set; } = "";
    public DateTime StartDate { get; set; }
    public DateTime EndDate { get; set; }
    public bool IsActive { get; set; }
    public int RemainingDays { get; set; }
    public SubscriptionPlan Plan { get; set; } = new();
}

public sealed class SubscriptionTransaction
{
    public Guid Id { get; set; }
    public decimal Amount { get; set; }
    public string StatusLabel { get; set; } = "";
    public string TypeLabel { get; set; } = "";
    public DateTime CreatedAt { get; set; }
}

public sealed class SubscriptionPaymentSession
{
    public Guid TransactionId { get; set; }
    public string PaymentMethod { get; set; } = "";
    public string PlanName { get; set; } = "";
    public decimal Amount { get; set; }
    public string PaymentContent { get; set; } = "";
    public string CheckoutUrl { get; set; } = "";
    public string QrCodeUrl { get; set; } = "";
    public string BankId { get; set; } = "";
    public string AccountNumber { get; set; } = "";
    public string AccountName { get; set; } = "";
    public DateTime ExpiresAt { get; set; }
}

public sealed class SubscriptionPaymentStatus
{
    public Guid TransactionId { get; set; }
    public string TransactionStatusLabel { get; set; } = "";
    public string PlanName { get; set; } = "";
    public bool SubscriptionActivated { get; set; }
    public string? CheckoutUrl { get; set; }
}

public sealed class SubscriptionPage
{
    public List<SubscriptionPlan> Plans { get; set; } = [];
    public SubscriptionCurrent? Current { get; set; }
    public List<SubscriptionCurrent> History { get; set; } = [];
    public List<SubscriptionTransaction> Transactions { get; set; } = [];
    public string? Role { get; set; }
    public string? Error { get; set; }
}
