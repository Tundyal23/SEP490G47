using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface ICustomerSupportHistoryRepository
{
    Task<User?> GetCustomerWithRolesAsync(Guid customerUserId);
    Task<(int Total, int Received, int InProgress, int Resolved, int Closed)> GetSummaryAsync(
        Guid customerUserId,
        CustomerSupportHistoryQuery query);
    Task<(List<CustomerSupportRequest> Items, int Total)> GetPagedRequestsAsync(
        Guid customerUserId,
        CustomerSupportHistoryQuery query);
    Task<List<AuditLog>> GetAccountStatusHistoryAsync(Guid customerUserId, CustomerSupportHistoryQuery query);
    Task<List<AuditLog>> GetSupportRequestAuditLogsAsync(
        IReadOnlyCollection<Guid> requestIds,
        CustomerSupportHistoryQuery query);
    Task<List<AuditLog>> GetLoginAssistanceAuditLogsAsync(Guid customerUserId, CustomerSupportHistoryQuery query);
    Task<List<AuditLog>> GetDirectNotificationAuditLogsAsync(Guid customerUserId, CustomerSupportHistoryQuery query);
}
