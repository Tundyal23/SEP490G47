using CareNest_Web.Models.Family;

namespace CareNest_Web.Models;

public sealed class RecommendationList<T>
{
    public List<T> Items { get; set; } = [];
    public bool UsesAiSemanticRanking { get; set; }
    public DateTime GeneratedAt { get; set; }
}

public sealed class RecommendedCaregiver
{
    public Guid CaregiverProfileId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public string? Bio { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public int? YearsOfExperience { get; set; }
    public decimal? ExpectedRateMin { get; set; }
    public decimal? ExpectedRateMax { get; set; }
    public decimal? AverageRating { get; set; }
    public List<string> Reasons { get; set; } = [];
    public RecommendationScore Score { get; set; } = new();
}

public sealed class RecommendedCareRequest
{
    public Guid CareRequestId { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public decimal? RateMin { get; set; }
    public decimal? RateMax { get; set; }
    public List<string> Reasons { get; set; } = [];
    public RecommendationScore Score { get; set; } = new();
}

public sealed class RecommendationScore
{
    public decimal Overall { get; set; }
}

public sealed class FamilyRecommendationsPage
{
    public List<CareRequestDto> CareRequests { get; set; } = [];
    public Guid? SelectedCareRequestId { get; set; }
    public List<RecommendedCaregiver> Items { get; set; } = [];
    public string? Error { get; set; }
}

public sealed class CaregiverRecommendationsPage
{
    public List<RecommendedCareRequest> Items { get; set; } = [];
    public string? Error { get; set; }
}
