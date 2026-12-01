using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IBookingRepository
{
    Task<T> WithFamilyBookingLockAsync<T>(Guid familyUserId, Func<Task<T>> operation);
    Task<FamilyProfile?> GetFamilyProfileAsync(Guid familyUserId);
    Task<CaregiverProfile?> GetCaregiverProfileAsync(Guid caregiverUserId);
    Task<CareApplication?> GetApprovedApplicationForFamilyAsync(Guid applicationId, Guid familyUserId);
    Task<ContactRequest?> GetAcceptedContactRequestForFamilyAsync(Guid contactRequestId, Guid familyUserId);
    Task<ElderProfile?> GetElderProfileForFamilyAsync(Guid elderProfileId, Guid familyProfileId);
    Task<bool> HasActiveBookingForCareRequestAsync(Guid careRequestId);
    Task<bool> HasActiveBookingForPairAsync(Guid familyProfileId, Guid caregiverProfileId);
    Task<BookingRecord?> GetActiveBookingForCareRequestAsync(Guid careRequestId);
    Task<BookingRecord?> GetActiveBookingForPairAsync(Guid familyProfileId, Guid caregiverProfileId);
    Task<ContractTemplate?> GetDefaultActiveContractTemplateAsync();
    Task<BookingRecord?> GetBookingForFamilyAsync(Guid bookingId, Guid familyUserId);
    Task<BookingRecord?> GetBookingForCaregiverAsync(Guid bookingId, Guid caregiverUserId);
    Task<BookingRecord?> GetBookingForParticipantAsync(Guid bookingId, Guid userId);
    Task<Contract?> GetContractForParticipantAsync(Guid contractId, Guid userId);
    Task<Contract?> GetContractForFamilyAsync(Guid contractId, Guid familyUserId);
    Task<Contract?> GetContractForCaregiverAsync(Guid contractId, Guid caregiverUserId);
    Task<(List<BookingRecord> Items, int Total)> GetBookingsForFamilyAsync(Guid familyUserId, int? status, int skip, int take);
    Task<(List<BookingRecord> Items, int Total)> GetBookingsForCaregiverAsync(Guid caregiverUserId, int? status, int skip, int take);
    Task<(List<Contract> Items, int Total)> GetContractsForFamilyAsync(
        Guid familyUserId, int? contractStatus, int? bookingStatus, string? search, DateOnly? fromDate, DateOnly? toDate, int skip, int take);
    Task<(List<Contract> Items, int Total)> GetContractsForCaregiverAsync(
        Guid caregiverUserId, int? contractStatus, int? bookingStatus, string? search, DateOnly? fromDate, DateOnly? toDate, int skip, int take);
    Task<List<CareApplication>> GetApprovedApplicationsForFamilyAsync(Guid familyUserId);
    void AddBooking(BookingRecord booking);
    void AddCareRequest(CareRequest careRequest);
    void AddContract(Contract contract);
    void AddContractScheduleSlots(IEnumerable<ContractScheduleSlot> slots);
    Task SaveChangesAsync();
}
