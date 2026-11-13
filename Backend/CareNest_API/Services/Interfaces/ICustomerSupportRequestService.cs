using CareNest_API.DTOs.CustomerSupport;

namespace CareNest_API.Services.Interfaces;

public interface ICustomerSupportRequestService
{
    Task<CustomerSupportRequestListResponse> GetRequestsAsync(Guid supportUserId, CustomerSupportRequestListQuery query);
    Task<CustomerSupportRequestDetailResponse?> GetRequestDetailAsync(Guid requestId);
    Task<CustomerSupportRequestDetailResponse> CreateRequestAsync(Guid supportUserId, CreateCustomerSupportRequest request);
    Task<CustomerSupportRequestDetailResponse> AssignRequestAsync(Guid requestId, Guid supportUserId, AssignCustomerSupportRequest request);
    Task<CustomerSupportRequestDetailResponse> UpdateStatusAsync(Guid requestId, Guid supportUserId, UpdateCustomerSupportRequestStatus request);
    Task<CustomerSupportRequestNoteResponse> AddNoteAsync(Guid requestId, Guid supportUserId, AddCustomerSupportRequestNote request);
}
