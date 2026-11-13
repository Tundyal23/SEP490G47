using CareNest_API.DTOs.Booking;

namespace CareNest_API.Services.Interfaces;

public interface IBookingService
{
    Task<IReadOnlyList<ApprovedApplicationForBookingResponse>> GetApprovedApplicationsAsync(Guid familyUserId);
    Task<BookingResponse> CreateAsync(Guid familyUserId, CreateBookingRequest request);
    Task<BookingResponse> CreateDirectHireAsync(Guid familyUserId, Guid contactRequestId, CreateDirectHireBookingRequest request);
    Task<BookingResponse> UpdateAsync(Guid familyUserId, Guid bookingId, UpdateBookingRequest request);
    Task<BookingResponse> RespondAsync(Guid caregiverUserId, Guid bookingId, RespondBookingRequest request);
    Task<BookingListResponse> GetForFamilyAsync(Guid familyUserId, BookingListQuery query);
    Task<BookingListResponse> GetForCaregiverAsync(Guid caregiverUserId, BookingListQuery query);
    Task<FamilyCareAgreementListResponse> GetFamilyCareAgreementsAsync(Guid familyUserId, FamilyCareAgreementListQuery query);
    Task<FamilyCareAgreementDetailResponse> GetFamilyCareAgreementDetailAsync(Guid familyUserId, Guid contractId);
    Task<CaregiverCareAgreementListResponse> GetCaregiverCareAgreementsAsync(Guid caregiverUserId, CaregiverCareAgreementListQuery query);
    Task<CaregiverCareAgreementDetailResponse> GetCaregiverCareAgreementDetailAsync(Guid caregiverUserId, Guid contractId);
    Task<BookingResponse> GetDetailAsync(Guid userId, Guid bookingId);
    Task<CareAgreementResponse> GetCareAgreementAsync(Guid userId, Guid bookingId);
    Task<CareAgreementResponse> SignCareAgreementAsync(Guid userId, Guid contractId);
    Task<(byte[] Content, string FileName)> DownloadCareAgreementPdfAsync(Guid userId, Guid contractId);
}
