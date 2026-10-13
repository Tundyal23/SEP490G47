using System.Globalization;
using System.Net.Http.Headers;
using System.Text.Json;
using System.Text.Json.Serialization;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public class GeocodingService : IGeocodingService
{
    private static readonly JsonSerializerOptions JsonOptions = new() { PropertyNameCaseInsensitive = true };
    private readonly HttpClient _httpClient;
    private readonly ILogger<GeocodingService> _logger;

    public GeocodingService(IHttpClientFactory httpClientFactory, ILogger<GeocodingService> logger)
    {
        _httpClient = httpClientFactory.CreateClient("Nominatim");
        _logger = logger;
    }

    public async Task<(decimal Lat, decimal Lng)?> GeocodeAsync(
        string? location, string? city, string? district, CancellationToken cancellationToken = default)
    {
        var queries = new[]
        {
            JoinAddress(location, district, city),
            JoinAddress(location, null, city),
            JoinAddress(null, district, city),
            JoinAddress(null, null, city)
        }
        .Where(query => !string.IsNullOrWhiteSpace(query))
        .Distinct(StringComparer.OrdinalIgnoreCase);

        foreach (var query in queries)
        {
            var coordinates = await TryGeocodeAsync(query!, cancellationToken);
            if (coordinates.HasValue)
                return coordinates;
        }

        return null;
    }

    public double CalculateDistanceKm(decimal latitude1, decimal longitude1, decimal latitude2, decimal longitude2)
    {
        const double earthRadiusKm = 6371d;
        var latitudeDelta = ToRadians((double)(latitude2 - latitude1));
        var longitudeDelta = ToRadians((double)(longitude2 - longitude1));
        var firstLatitude = ToRadians((double)latitude1);
        var secondLatitude = ToRadians((double)latitude2);
        var a = Math.Sin(latitudeDelta / 2) * Math.Sin(latitudeDelta / 2) +
                Math.Cos(firstLatitude) * Math.Cos(secondLatitude) *
                Math.Sin(longitudeDelta / 2) * Math.Sin(longitudeDelta / 2);
        return Math.Round(earthRadiusKm * 2 * Math.Atan2(Math.Sqrt(a), Math.Sqrt(1 - a)), 1);
    }

    private async Task<(decimal Lat, decimal Lng)?> TryGeocodeAsync(string query, CancellationToken cancellationToken)
    {
        try
        {
            var url = $"search?q={Uri.EscapeDataString(query + ", Vietnam")}&format=json&limit=1&countrycodes=vn";
            using var request = new HttpRequestMessage(HttpMethod.Get, url);
            request.Headers.UserAgent.Add(new ProductInfoHeaderValue("CareNest", "1.0"));
            request.Headers.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));
            using var response = await _httpClient.SendAsync(request, cancellationToken);
            if (!response.IsSuccessStatusCode)
                return null;

            var results = JsonSerializer.Deserialize<NominatimResult[]>(await response.Content.ReadAsStringAsync(cancellationToken), JsonOptions);
            var result = results?.FirstOrDefault();
            return result != null &&
                   decimal.TryParse(result.Latitude, NumberStyles.Float, CultureInfo.InvariantCulture, out var latitude) &&
                   decimal.TryParse(result.Longitude, NumberStyles.Float, CultureInfo.InvariantCulture, out var longitude)
                ? (latitude, longitude)
                : null;
        }
        catch (HttpRequestException exception)
        {
            _logger.LogWarning(exception, "Geocoding request failed for {Query}", query);
            return null;
        }
        catch (TaskCanceledException exception) when (!cancellationToken.IsCancellationRequested)
        {
            _logger.LogWarning(exception, "Geocoding request timed out for {Query}", query);
            return null;
        }
    }

    private static string? JoinAddress(string? location, string? district, string? city)
    {
        var parts = new[] { location, district, city }
            .Where(part => !string.IsNullOrWhiteSpace(part))
            .Select(part => part!.Trim())
            .ToList();
        return parts.Count == 0 ? null : string.Join(", ", parts);
    }

    private static double ToRadians(double degrees) => degrees * Math.PI / 180d;

    private sealed class NominatimResult
    {
        [JsonPropertyName("lat")]
        public string Latitude { get; set; } = string.Empty;

        [JsonPropertyName("lon")]
        public string Longitude { get; set; } = string.Empty;
    }
}
