using CareNest_API.DTOs.CareRequest;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CaregiverCareRequestDiscoveryService(
    ICareRepository repository,
    IFavoriteRepository favoriteRepository)
    : ICaregiverCareRequestDiscoveryService
{
    public async Task<CaregiverCareRequestDiscoveryListResponse> GetListAsync(
        Guid userId,
        CaregiverCareRequestDiscoveryQuery query)
    {
        NormalizeAndValidate(query);
        var caregiver = await GetCaregiverAsync(userId);
        var (items, totalCount) = await repository.GetDiscoverableCareRequestsAsync(query, caregiver.Id, userId);
        var favoriteIds = await favoriteRepository.getFavoriteCareRequestIds(caregiver.Id, items.Select(item => item.Id));

        return new CaregiverCareRequestDiscoveryListResponse
        {
            Items = items.Select(item => CaregiverCareRequestDiscoveryMapper.MapItem(item, favoriteIds.Contains(item.Id))).ToList(),
            Page = query.Page,
            PageSize = query.PageSize,
            TotalCount = totalCount,
            TotalPages = totalCount == 0 ? 0 : (int)Math.Ceiling(totalCount / (double)query.PageSize)
        };
    }

    public async Task<CaregiverCareRequestDiscoveryDetailResponse> GetDetailAsync(Guid userId, Guid careRequestId)
    {
        var caregiver = await GetCaregiverAsync(userId);
        var request = await repository.GetDiscoverableCareRequestDetailAsync(careRequestId, caregiver.Id, userId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu chăm sóc hoặc yêu cầu này không còn khả dụng.");

        var isFavorite = await favoriteRepository.isFavoriteCareRequest(caregiver.Id, request.Id);
        return CaregiverCareRequestDiscoveryMapper.MapDetail(request, isFavorite);
    }

    public Task<CaregiverCareRequestFilterOptionsResponse> GetFilterOptionsAsync() =>
        repository.GetCaregiverCareRequestFilterOptionsAsync();

    private async Task<CaregiverProfile> GetCaregiverAsync(Guid userId) =>
        await repository.GetCaregiverProfileForDiscoveryAsync(userId)
        ?? throw new UnauthorizedAccessException("Tài khoản không có hồ sơ Caregiver hợp lệ.");

    private static void NormalizeAndValidate(CaregiverCareRequestDiscoveryQuery query)
    {
        query.Search = string.IsNullOrWhiteSpace(query.Search) ? null : query.Search.Trim();
        query.City = string.IsNullOrWhiteSpace(query.City) ? null : query.City.Trim();
        query.District = string.IsNullOrWhiteSpace(query.District) ? null : query.District.Trim();
        query.SortBy = string.IsNullOrWhiteSpace(query.SortBy) ? "newest" : query.SortBy.Trim().ToLowerInvariant();

        if (query.SortBy is not ("newest" or "rate_low_to_high" or "rate_high_to_low"))
            throw new ArgumentException("sortBy chỉ hỗ trợ newest, rate_low_to_high hoặc rate_high_to_low.");

        if (query.MinRate.HasValue && query.MaxRate.HasValue && query.MinRate.Value > query.MaxRate.Value)
            throw new ArgumentException("minRate không được lớn hơn maxRate.");
    }

}
