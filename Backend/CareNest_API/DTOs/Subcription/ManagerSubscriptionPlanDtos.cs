using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.Subcription;

public sealed class ManagerSubscriptionPlanListQuery
{
    public string? Search { get; set; }
    public string? TargetRole { get; set; }
    public bool? IsActive { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public sealed class ManagerSubscriptionPlanBenefitRequest
{
    [Range(0, 1000)]
    public int MonthlyCareRequestLimit { get; set; }

    [Range(0, 1000)]
    public int MonthlyContactRequestLimit { get; set; }

    [Range(0, 1000)]
    public int MonthlyApplicationLimit { get; set; }

    public bool FeaturedBadge { get; set; }
    public bool SearchPriority { get; set; }

    [Range(0, 3650)]
    public int ListingDurationDays { get; set; }
}

public sealed class ManagerSubscriptionPlanUpsertRequest
{
    [Required]
    [StringLength(100, MinimumLength = 2)]
    public string Name { get; set; } = string.Empty;

    [StringLength(500)]
    public string? Description { get; set; }

    [Required]
    public string TargetRole { get; set; } = string.Empty;

    [Range(typeof(decimal), "0", "999999999")]
    public decimal Price { get; set; }

    [Range(1, 3650)]
    public int DurationDays { get; set; }

    [MinLength(1)]
    public List<string> Features { get; set; } = [];

    [Required]
    public ManagerSubscriptionPlanBenefitRequest Benefits { get; set; } = new();

    public bool CanUseRecommendation { get; set; }
    public bool IsActive { get; set; } = true;
}

public sealed class ManagerSubscriptionPlanStatusRequest
{
    public bool IsActive { get; set; }
}

public sealed class ManagerSubscriptionPlanDisplayOrderItemRequest
{
    public Guid Id { get; set; }

    [Range(0, 9999)]
    public int SortOrder { get; set; }
}

public sealed class ManagerSubscriptionPlanDisplayOrderRequest
{
    [Required]
    [MinLength(1)]
    public List<ManagerSubscriptionPlanDisplayOrderItemRequest> Items { get; set; } = [];
}

public class ManagerSubscriptionPlanListItemResponse
{
    public Guid Id { get; set; }
    public string Code { get; set; } = string.Empty;
    public string TargetRole { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public decimal Price { get; set; }
    public int DurationDays { get; set; }
    public int SortOrder { get; set; }
    public bool IsActive { get; set; }
    public int FeatureCount { get; set; }
    public int ActiveSubscriberCount { get; set; }
    public bool CanUseRecommendation { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
}

public sealed class ManagerSubscriptionPlanDetailResponse : ManagerSubscriptionPlanListItemResponse
{
    public string? Description { get; set; }
    public IReadOnlyList<string> Features { get; set; } = [];
    public SubscriptionBenefitResponse Benefits { get; set; } = new();
}

public sealed class ManagerSubscriptionPlanListResponse
{
    public int Total { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public IReadOnlyList<ManagerSubscriptionPlanListItemResponse> Items { get; set; } = [];
}
