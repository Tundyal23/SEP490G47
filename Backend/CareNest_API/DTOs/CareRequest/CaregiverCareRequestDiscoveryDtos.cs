using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.CareRequest;

public sealed class CaregiverCareRequestDiscoveryQuery
{
    public string? Search { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }

    [Range(1, 10)]
    public int? CareType { get; set; }

    public List<Guid>? SkillIds { get; set; }

    [Range(0, double.MaxValue)]
    public decimal? MinRate { get; set; }

    [Range(0, double.MaxValue)]
    public decimal? MaxRate { get; set; }

    [Range(0, 6)]
    public int? DayOfWeek { get; set; }

    [Range(0, 3)]
    public int? TimeSlot { get; set; }

    [Range(-90, 90)]
    public double? MinLat { get; set; }

    [Range(-90, 90)]
    public double? MaxLat { get; set; }

    [Range(-180, 180)]
    public double? MinLng { get; set; }

    [Range(-180, 180)]
    public double? MaxLng { get; set; }

    public string? SortBy { get; set; } = "newest";

    [Range(1, int.MaxValue)]
    public int Page { get; set; } = 1;

    [Range(1, 50)]
    public int PageSize { get; set; } = 12;
}

public sealed class CaregiverCareRequestSkillResponse
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Category { get; set; }
    public bool IsRequired { get; set; }
}

public sealed class CaregiverCareRequestScheduleResponse
{
    public int DayOfWeek { get; set; }
    public int TimeSlot { get; set; }
    public bool IsRequired { get; set; }
}

public class CaregiverCareRequestDiscoveryItemResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public int CareType { get; set; }
    public decimal? RateMin { get; set; }
    public decimal? RateMax { get; set; }
    public int? RateType { get; set; }
    public bool RateNegotiable { get; set; }
    public int NumberOfElders { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Location { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
    public int? MinCaregiverAge { get; set; }
    public int? MaxCaregiverAge { get; set; }
    public DateTime? PublishedAt { get; set; }
    public DateTime? ExpiresAt { get; set; }
    public List<CaregiverCareRequestSkillResponse> Requirements { get; set; } = [];
    public List<CaregiverCareRequestScheduleResponse> Schedule { get; set; } = [];
    public Guid? ApplicationId { get; set; }
    public int? ApplicationStatus { get; set; }
    public string? ApplicationStatusLabel { get; set; }
    public bool CanApply { get; set; }
    public bool IsFavorite { get; set; }
    public bool IsOwner { get; set; }
    public int Status { get; set; }
    public int ModerationStatus { get; set; }
    public int ApplicationCount { get; set; }
}

public sealed class CaregiverCareRequestDiscoveryDetailResponse : CaregiverCareRequestDiscoveryItemResponse
{
}

public sealed class CaregiverCareRequestDiscoveryListResponse
{
    public List<CaregiverCareRequestDiscoveryItemResponse> Items { get; set; } = [];
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int TotalCount { get; set; }
    public int TotalPages { get; set; }
}

public sealed class FavoriteCareRequestToggleResponse
{
    public Guid CareRequestId { get; set; }
    public bool IsFavorite { get; set; }
}

public sealed class CaregiverCareRequestFilterSkillResponse
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Category { get; set; }
}

public sealed class CaregiverCareRequestFilterOptionsResponse
{
    public List<string> Cities { get; set; } = [];
    public Dictionary<string, List<string>> DistrictsByCity { get; set; } = [];
    public List<int> CareTypes { get; set; } = [];
    public List<CaregiverCareRequestFilterSkillResponse> Skills { get; set; } = [];
}
