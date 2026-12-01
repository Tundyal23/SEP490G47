using System.Diagnostics;
using CareNest_API.DTOs.CareRequest;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.Caching.Memory;

namespace CareNest_API.Services;

public sealed class CaregiverCareRequestDiscoveryService(
    ICareRepository repository,
    ICareApplicationRepository applicationRepository,
    IFavoriteRepository favoriteRepository,
    IMemoryCache cache,
    ILogger<CaregiverCareRequestDiscoveryService> logger)
    : ICaregiverCareRequestDiscoveryService
{
    private const string FilterOptionsCacheKey = "caregiver-care-request-filter-options";

    public async Task<CaregiverCareRequestDiscoveryListResponse> GetListAsync(
        Guid userId,
        CaregiverCareRequestDiscoveryQuery query)
    {
        var stopwatch = Stopwatch.StartNew();
        NormalizeAndValidate(query);
        var caregiver = await GetCaregiverAsync(userId);
        var eligibility = await CaregiverApplicationEligibility.CheckAsync(caregiver, applicationRepository);
        var (items, totalCount) = await repository.GetDiscoverableCareRequestsAsync(query, caregiver.Id, userId);
        var favoriteIds = await favoriteRepository.getFavoriteCareRequestIds(caregiver.Id, items.Select(item => item.Id));

        logger.LogInformation(
            "Caregiver job discovery completed in {ElapsedMilliseconds}ms. Page {Page}/{PageSize}; {ReturnedCount} items of {TotalCount}.",
            stopwatch.ElapsedMilliseconds,
            query.Page,
            query.PageSize,
            items.Count,
            totalCount);

        return new CaregiverCareRequestDiscoveryListResponse
        {
            Items = items.Select(item => CaregiverCareRequestDiscoveryMapper.MapItem(
                item, favoriteIds.Contains(item.Id), eligibility)).ToList(),
            Page = query.Page,
            PageSize = query.PageSize,
            TotalCount = totalCount,
            TotalPages = totalCount == 0 ? 0 : (int)Math.Ceiling(totalCount / (double)query.PageSize)
        };
    }

    public async Task<CaregiverCareRequestDiscoveryListResponse> GetPublicListAsync(
        CaregiverCareRequestDiscoveryQuery query)
    {
        NormalizeAndValidate(query);
        var (items, totalCount) = await repository.GetDiscoverableCareRequestsAsync(
            query,
            Guid.Empty,
            Guid.Empty);

        return new CaregiverCareRequestDiscoveryListResponse
        {
            Items = items.Select(item => CaregiverCareRequestDiscoveryMapper.MapItem(item, false)).ToList(),
            Page = query.Page,
            PageSize = query.PageSize,
            TotalCount = totalCount,
            TotalPages = totalCount == 0 ? 0 : (int)Math.Ceiling(totalCount / (double)query.PageSize)
        };
    }

    public async Task<CaregiverCareRequestDiscoveryDetailResponse> GetDetailAsync(Guid userId, Guid careRequestId)
    {
        var caregiver = await GetCaregiverAsync(userId);
        var eligibility = await CaregiverApplicationEligibility.CheckAsync(caregiver, applicationRepository);
        var request = await repository.GetDiscoverableCareRequestDetailAsync(careRequestId, caregiver.Id, userId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu chăm sóc hoặc yêu cầu này không còn khả dụng.");

        var isFavorite = await favoriteRepository.isFavoriteCareRequest(caregiver.Id, request.Id);
        return CaregiverCareRequestDiscoveryMapper.MapDetail(request, isFavorite, eligibility);
    }

    public async Task<CaregiverCareRequestFilterOptionsResponse> GetFilterOptionsAsync()
    {
        if (cache.TryGetValue(FilterOptionsCacheKey, out CaregiverCareRequestFilterOptionsResponse? cached)
            && cached is not null)
        {
            logger.LogDebug("Caregiver job filter options served from cache.");
            return cached;
        }

        var stopwatch = Stopwatch.StartNew();
        var options = await repository.GetCaregiverCareRequestFilterOptionsAsync();
        cache.Set(FilterOptionsCacheKey, options, TimeSpan.FromMinutes(2));
        logger.LogInformation(
            "Caregiver job filter options rebuilt in {ElapsedMilliseconds}ms.",
            stopwatch.ElapsedMilliseconds);
        return options;
    }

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
