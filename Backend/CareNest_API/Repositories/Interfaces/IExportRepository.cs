using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IExportRepository
{
    Task<(decimal TotalRevenue, decimal CurrentMonthRevenue, int TotalSubscriptions, int CurrentMonthSubscriptions,
        int TotalCareRequests, int TotalApplications, int TotalBookings)> GetSummaryAsync(DateTime nowUtc);
    Task<List<User>> GetUsersAsync();
    Task<List<Transaction>> GetTransactionsAsync();
    Task<List<UserSubscription>> GetSubscriptionsAsync();
    Task<List<CareRequest>> GetCareRequestsAsync();
    Task<List<CareApplication>> GetCareApplicationsAsync();
    Task<List<BookingRecord>> GetBookingsAsync();
    Task<List<Report>> GetReportsAsync();
}
