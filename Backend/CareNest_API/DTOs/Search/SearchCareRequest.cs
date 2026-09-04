namespace CareNest_API.DTOs.Search;
    public class SearchCareRequest
    {
    public string? City { get; set; }
    public string? District { get; set; }
    public decimal? RateMin { get; set; }
    public int? CareType { get; set; }
    public double? MinLat { get; set; }
    public double? MaxLat { get; set; }
    public double? MinLng { get; set; }
    public double? MaxLng { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
    public double? CaregiverLat { get; set; }
    public double? CaregiverLng { get; set; }
}

