using CareNest_API.DTOs.Address;

namespace CareNest_API.Services.Interfaces;

public interface ILocationService
{
    Task<IReadOnlyList<ProvinceLocationDto>> GetLocationTreeAsync(CancellationToken cancellationToken = default);
    Task<List<LocationApproxSuggestion>> SuggestApproximateAsync(string query, int limit, CancellationToken cancellationToken = default);
}
