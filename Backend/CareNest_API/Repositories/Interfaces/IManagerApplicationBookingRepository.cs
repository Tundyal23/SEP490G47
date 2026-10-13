using CareNest_API.DTOs.CareApplication;
using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IManagerApplicationBookingRepository
{
    Task<(List<CareApplication> Items, int Total)> GetApplicationsAsync(
        ManagerApplicationListQuery query,
        DateOnly currentDate);
    Task<CareApplication?> GetApplicationByIdAsync(Guid applicationId);
    Task<(List<BookingRecord> Items, int Total)> GetBookingsAsync(
        ManagerBookingListQuery query,
        DateOnly currentDate);
    Task<BookingRecord?> GetBookingByIdAsync(Guid bookingId);
    Task<ManagerApplicationBookingOverviewResponse> GetOverviewAsync(DateOnly currentDate);
}
