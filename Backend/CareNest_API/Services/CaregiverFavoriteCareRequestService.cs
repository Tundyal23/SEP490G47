using CareNest_API.DTOs.CareRequest;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CaregiverFavoriteCareRequestService(
    ICareRepository careRepository,
    IFavoriteRepository favoriteRepository) : ICaregiverFavoriteCareRequestService
{
    public async Task<FavoriteCareRequestToggleResponse> ToggleAsync(Guid userId, Guid careRequestId)
    {
        var caregiver = await GetCaregiverAsync(userId);
        var request = await careRepository.GetDiscoverableCareRequestDetailAsync(careRequestId, caregiver.Id, userId);
        if (request == null)
        {
            throw new KeyNotFoundException(
                "Không tìm thấy yêu cầu chăm sóc hoặc yêu cầu này không còn khả dụng để lưu.");
        }

        var isFavorite = await favoriteRepository.toggleFavoriteCareRequest(caregiver.Id, careRequestId, userId);
        return new FavoriteCareRequestToggleResponse
        {
            CareRequestId = careRequestId,
            IsFavorite = isFavorite
        };
    }

    public async Task<CaregiverCareRequestDiscoveryListResponse> GetFavoritesAsync(Guid userId, int page, int pageSize)
    {
        var caregiver = await GetCaregiverAsync(userId);
        var normalizedPage = Math.Max(page, 1);
        var normalizedPageSize = Math.Clamp(pageSize, 1, 50);
        var (items, totalCount) = await favoriteRepository.getFavoriteCareRequests(
            caregiver.Id,
            normalizedPage,
            normalizedPageSize);

        return new CaregiverCareRequestDiscoveryListResponse
        {
            Items = items.Select(item => CaregiverCareRequestDiscoveryMapper.MapItem(item, true)).ToList(),
            Page = normalizedPage,
            PageSize = normalizedPageSize,
            TotalCount = totalCount,
            TotalPages = totalCount == 0 ? 0 : (int)Math.Ceiling(totalCount / (double)normalizedPageSize)
        };
    }

    private async Task<CaregiverProfile> GetCaregiverAsync(Guid userId) =>
        await careRepository.GetCaregiverProfileForDiscoveryAsync(userId)
        ?? throw new UnauthorizedAccessException("Tài khoản không có hồ sơ Caregiver hợp lệ.");
}
