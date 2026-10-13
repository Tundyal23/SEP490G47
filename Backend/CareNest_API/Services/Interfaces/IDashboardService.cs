using CareNest_API.DTOs.Dashboard;

namespace CareNest_API.Services.Interfaces;
    public interface IDashboardService
    {
    Task<AdminDashboardStatsDto> GetAdminDashboardStatsAsync();
    Task<ModeratorDashboardStatsDto> GetModeratorDashboardStatsAsync();
    Task<ManagerDashboardStatsDto> GetManagerDashboardStatsAsync();
}

