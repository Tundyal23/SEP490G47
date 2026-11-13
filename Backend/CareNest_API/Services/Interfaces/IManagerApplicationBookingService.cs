using CareNest_API.DTOs.CareApplication;

namespace CareNest_API.Services.Interfaces;

public interface IManagerApplicationBookingService
{
    Task<ManagerApplicationBookingOverviewResponse> GetOverviewAsync();
    Task<ManagerApplicationListResponse> GetApplicationsAsync(ManagerApplicationListQuery query);
    Task<ManagerApplicationDetailResponse?> GetApplicationDetailAsync(Guid applicationId);
    Task<ManagerBookingListResponse> GetBookingsAsync(ManagerBookingListQuery query);
    Task<ManagerBookingDetailResponse?> GetBookingDetailAsync(Guid bookingId);
}
