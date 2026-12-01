using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.Recommendation;

public sealed class RecommendationQuery
{
    [Range(1, 20)]
    public int TopK { get; set; } = 10;
}

public sealed class RecommendationScoreResponse
{
    public decimal Overall { get; init; }
    public decimal? Semantic { get; init; }
    public decimal Skill { get; init; }
    public decimal Availability { get; init; }
    public decimal Rate { get; init; }
    public decimal Distance { get; init; }
    public decimal Rating { get; init; }
}

public sealed class RecommendedCaregiverResponse
{
    public Guid CaregiverProfileId { get; init; }
    public Guid UserId { get; init; }
    public string FullName { get; init; } = string.Empty;
    public string? AvatarUrl { get; init; }
    public string? Bio { get; init; }
    public string? City { get; init; }
    public string? District { get; init; }
    public int? YearsOfExperience { get; init; }
    public decimal? ExpectedRateMin { get; init; }
    public decimal? ExpectedRateMax { get; init; }
    public decimal? AverageRating { get; init; }
    public int VerificationStatus { get; init; }
    public List<string> Skills { get; init; } = [];
    public RecommendationScoreResponse Score { get; init; } = new();
    public List<string> Reasons { get; init; } = [];
}

public sealed class RecommendedCareRequestResponse
{
    public Guid CareRequestId { get; init; }
    public string Title { get; init; } = string.Empty;
    public string? Description { get; init; }
    public int CareType { get; init; }
    public string? City { get; init; }
    public string? District { get; init; }
    public decimal? RateMin { get; init; }
    public decimal? RateMax { get; init; }
    public bool RateNegotiable { get; init; }
    public DateTime? PublishedAt { get; init; }
    public DateTime? ExpiresAt { get; init; }
    public List<string> RequiredSkills { get; init; } = [];
    public RecommendationScoreResponse Score { get; init; } = new();
    public List<string> Reasons { get; init; } = [];
}

public sealed class CaregiverRecommendationListResponse
{
    public List<RecommendedCaregiverResponse> Items { get; init; } = [];
    public bool UsesAiSemanticRanking { get; init; }
    public DateTime GeneratedAt { get; init; }
}

public sealed class CareRequestRecommendationListResponse
{
    public List<RecommendedCareRequestResponse> Items { get; init; } = [];
    public bool CanApply { get; init; }
    public string? ApplyBlockReason { get; init; }
    public bool UsesAiSemanticRanking { get; init; }
    public DateTime GeneratedAt { get; init; }
}
