using CareNest_API.DTOs.ContactRequest;

namespace CareNest_API.Services.Interfaces;

public interface IContactRequestService
{
    Task<ContactRequestResponse> CreateAsync(Guid familyUserId, CreateContactRequestRequest request);
    Task<ContactRequestListResponse> GetForFamilyAsync(Guid familyUserId, ContactRequestListQuery query);
    Task<ContactRequestListResponse> GetForCaregiverAsync(Guid caregiverUserId, ContactRequestListQuery query);
    Task<ContactRequestResponse> GetDetailAsync(Guid userId, bool isFamily, Guid contactRequestId);
    Task<ContactRequestResponse> CancelAsync(Guid familyUserId, Guid contactRequestId);
    Task<ContactRequestResponse> RespondAsync(Guid caregiverUserId, Guid contactRequestId, RespondContactRequestRequest request);
}
