using CareNest_API.DTOs.Dashboard;

namespace CareNest_API.Services.Interfaces;

public interface ICaregiverDashboardService
{
    Task<CaregiverDashboardResponse> GetAsync(Guid caregiverUserId);
}
