namespace CareNest_API.Services.Interfaces;

public interface IGeocodingService
{
    Task<(decimal Lat, decimal Lng)?> GeocodeAsync(string? location, string? city, string? district, CancellationToken cancellationToken = default);
    double CalculateDistanceKm(decimal latitude1, decimal longitude1, decimal latitude2, decimal longitude2);
}
