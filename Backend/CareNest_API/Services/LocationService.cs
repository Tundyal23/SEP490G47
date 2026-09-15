using System.Globalization;
using System.Text;
using System.Text.Json;
using CareNest_API.DTOs.Address;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.Caching.Memory;

namespace CareNest_API.Services;

public class LocationService : ILocationService
{
    private const string CacheKey = "care-nest-location-tree";
    private readonly IWebHostEnvironment _environment;
    private readonly IMemoryCache _cache;
    private readonly ILogger<LocationService> _logger;

    public LocationService(IWebHostEnvironment environment, IMemoryCache cache, ILogger<LocationService> logger)
    {
        _environment = environment;
        _cache = cache;
        _logger = logger;
    }

    public async Task<IReadOnlyList<ProvinceLocationDto>> GetLocationTreeAsync(CancellationToken cancellationToken = default)
    {
        if (_cache.TryGetValue(CacheKey, out IReadOnlyList<ProvinceLocationDto>? cached) && cached != null)
            return cached;

        var path = Path.Combine(_environment.ContentRootPath, "Data", "vn-addresses.json");
        if (!File.Exists(path))
        {
            _logger.LogWarning("Vietnam address file was not found at {Path}", path);
            return [];
        }

        try
        {
            await using var stream = File.OpenRead(path);
            var data = await JsonSerializer.DeserializeAsync<List<ProvinceLocationDto>>(
                stream,
                new JsonSerializerOptions { PropertyNameCaseInsensitive = true },
                cancellationToken) ?? [];

            foreach (var province in data)
            {
                province.Name = province.Name.Trim();
                province.Districts ??= [];
                foreach (var district in province.Districts)
                {
                    district.Name = district.Name.Trim();
                    district.Wards ??= [];
                    foreach (var ward in district.Wards)
                        ward.Name = ward.Name.Trim();
                }
            }

            var result = data.AsReadOnly();
            _cache.Set(CacheKey, result, TimeSpan.FromHours(24));
            return result;
        }
        catch (JsonException exception)
        {
            _logger.LogWarning(exception, "Vietnam address data could not be parsed.");
            return [];
        }
    }

    public async Task<List<LocationApproxSuggestion>> SuggestApproximateAsync(string query, int limit, CancellationToken cancellationToken = default)
    {
        var tree = await GetLocationTreeAsync(cancellationToken);
        if (tree.Count == 0)
            return [];

        var normalized = Normalize(query);
        var matches = new List<LocationApproxSuggestion>();
        foreach (var province in tree)
        {
            AddMatch(matches, normalized, limit, province.Name, province, null, null);
            if (matches.Count >= limit)
                return matches;

            foreach (var district in province.Districts)
            {
                AddMatch(matches, normalized, limit, $"{district.Name}, {province.Name}", province, district, null);
                if (matches.Count >= limit)
                    return matches;

                foreach (var ward in district.Wards)
                {
                    AddMatch(matches, normalized, limit, $"{ward.Name}, {district.Name}, {province.Name}", province, district, ward);
                    if (matches.Count >= limit)
                        return matches;
                }
            }
        }

        return matches;
    }

    private static void AddMatch(
        ICollection<LocationApproxSuggestion> matches,
        string query,
        int limit,
        string displayName,
        ProvinceLocationDto province,
        DistrictLocationDto? district,
        WardLocationDto? ward)
    {
        if (matches.Count >= limit || !Normalize(displayName).Contains(query, StringComparison.Ordinal))
            return;

        var latitude = ward?.Latitude ?? district?.Latitude ?? province.Latitude;
        var longitude = ward?.Longitude ?? district?.Longitude ?? province.Longitude;
        if (!latitude.HasValue || !longitude.HasValue)
            return;

        matches.Add(new LocationApproxSuggestion
        {
            DisplayName = displayName,
            Latitude = latitude.Value,
            Longitude = longitude.Value,
            City = province.Name,
            District = district?.Name,
            Ward = ward?.Name
        });
    }

    private static string Normalize(string value)
    {
        var decomposed = value.Trim().ToLowerInvariant().Normalize(NormalizationForm.FormD);
        var builder = new StringBuilder(decomposed.Length);
        foreach (var character in decomposed)
        {
            if (CharUnicodeInfo.GetUnicodeCategory(character) != UnicodeCategory.NonSpacingMark)
                builder.Append(character);
        }

        return builder.ToString().Normalize(NormalizationForm.FormC).Replace("đ", "d");
    }
}
