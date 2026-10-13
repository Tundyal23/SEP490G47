using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.CustomerSupport;

public sealed class SendCustomerSupportNotificationRequest
{
    [Required]
    public Guid RecipientUserId { get; set; }

    [Required]
    [StringLength(200)]
    public string Title { get; set; } = string.Empty;

    [Required]
    [StringLength(1000)]
    public string Content { get; set; } = string.Empty;

    public Guid? CustomerSupportRequestId { get; set; }
}

public sealed class CustomerSupportNotificationResponse
{
    public Guid Id { get; set; }
    public Guid RecipientUserId { get; set; }
    public string RecipientName { get; set; } = string.Empty;
    public string RecipientEmail { get; set; } = string.Empty;
    public string RecipientRole { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public Guid? CustomerSupportRequestId { get; set; }
    public bool IsRead { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? ReadAt { get; set; }
}

public sealed class CustomerSupportNotificationListResponse
{
    public IReadOnlyList<CustomerSupportNotificationResponse> Items { get; set; } = [];
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int TotalCount { get; set; }
    public int TotalPages { get; set; }
}
