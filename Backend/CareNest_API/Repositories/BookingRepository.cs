using CareNest_API.Data;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class BookingRepository(CareNestDbContext db) : IBookingRepository
{
    public async Task<T> WithFamilyBookingLockAsync<T>(Guid familyUserId, Func<Task<T>> operation)
    {
        if (db.Database.CurrentTransaction != null)
        {
            await AcquireFamilyBookingLockAsync(familyUserId);
            return await operation();
        }

        await using var transaction = await db.Database.BeginTransactionAsync();
        await AcquireFamilyBookingLockAsync(familyUserId);
        var result = await operation();
        await transaction.CommitAsync();
        return result;
    }

    private async Task AcquireFamilyBookingLockAsync(Guid familyUserId)
    {
        var resource = $"CareNest:booking:family:{familyUserId:N}";
        try
        {
            await db.Database.ExecuteSqlInterpolatedAsync($@"
                DECLARE @result int;
                EXEC @result = sys.sp_getapplock @Resource={resource}, @LockMode='Exclusive',
                    @LockOwner='Transaction', @LockTimeout=15000;
                IF @result < 0 THROW 51001, 'Booking is busy. Please retry.', 1;");
        }
        catch (SqlException exception) when (exception.Number == 51001)
        {
            throw new InvalidOperationException("Đang có yêu cầu tạo booking khác được xử lý. Vui lòng thử lại.", exception);
        }
    }

    public Task<FamilyProfile?> GetFamilyProfileAsync(Guid familyUserId) =>
        db.FamilyProfiles.Include(profile => profile.User)
            .FirstOrDefaultAsync(profile => profile.UserId == familyUserId && !profile.IsDeleted && !profile.User.IsDeleted);

    public Task<CaregiverProfile?> GetCaregiverProfileAsync(Guid caregiverUserId) =>
        db.CaregiverProfiles.Include(profile => profile.User)
            .FirstOrDefaultAsync(profile => profile.UserId == caregiverUserId && !profile.IsDeleted && !profile.User.IsDeleted);

    public Task<CareApplication?> GetApprovedApplicationForFamilyAsync(Guid applicationId, Guid familyUserId) =>
        ApplicationDetailQuery().FirstOrDefaultAsync(application =>
            application.Id == applicationId &&
            application.Status == (int)CareApplicationStatus.Approved &&
            application.CareRequest.FamilyProfile.UserId == familyUserId);

    public Task<ContactRequest?> GetAcceptedContactRequestForFamilyAsync(Guid contactRequestId, Guid familyUserId) =>
        db.ContactRequests
            .Include(request => request.FamilyProfile)
                .ThenInclude(profile => profile.User)
            .Include(request => request.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .FirstOrDefaultAsync(request =>
                request.Id == contactRequestId &&
                request.FamilyProfile.UserId == familyUserId &&
                request.Status == (int)ContactRequestStatus.Accepted &&
                !request.IsDeleted &&
                !request.FamilyProfile.IsDeleted &&
                !request.FamilyProfile.User.IsDeleted &&
                !request.CaregiverProfile.IsDeleted &&
                !request.CaregiverProfile.User.IsDeleted &&
                request.CaregiverProfile.User.Status == (int)UserStatus.Active);

    public Task<ElderProfile?> GetElderProfileForFamilyAsync(Guid elderProfileId, Guid familyProfileId) =>
        db.ElderProfiles.FirstOrDefaultAsync(elder =>
            elder.Id == elderProfileId && elder.FamilyProfileId == familyProfileId && !elder.IsDeleted);

    public Task<bool> HasActiveBookingForCareRequestAsync(Guid careRequestId) =>
        db.BookingRecords.AnyAsync(booking =>
            !booking.IsDeleted &&
            booking.CareApplication.CareRequestId == careRequestId &&
            booking.Status != (int)BookingStatus.Declined);

    public Task<bool> HasActiveBookingForPairAsync(Guid familyProfileId, Guid caregiverProfileId) =>
        db.BookingRecords.AnyAsync(booking =>
            !booking.IsDeleted &&
            booking.FamilyProfileId == familyProfileId &&
            booking.CaregiverProfileId == caregiverProfileId &&
            booking.Status != (int)BookingStatus.Declined);

    public Task<BookingRecord?> GetActiveBookingForCareRequestAsync(Guid careRequestId) =>
        BookingDetailQuery().FirstOrDefaultAsync(booking =>
            booking.CareApplication.CareRequestId == careRequestId &&
            booking.Status != (int)BookingStatus.Declined);

    public Task<BookingRecord?> GetActiveBookingForPairAsync(Guid familyProfileId, Guid caregiverProfileId) =>
        BookingDetailQuery().FirstOrDefaultAsync(booking =>
            booking.FamilyProfileId == familyProfileId &&
            booking.CaregiverProfileId == caregiverProfileId &&
            booking.Status != (int)BookingStatus.Declined);

    public Task<ContractTemplate?> GetDefaultActiveContractTemplateAsync() =>
        db.ContractTemplates
            .Where(template => !template.IsDeleted && template.IsActive)
            .OrderByDescending(template => template.CreatedAt)
            .ThenByDescending(template => template.Id)
            .FirstOrDefaultAsync();

    public Task<BookingRecord?> GetBookingForFamilyAsync(Guid bookingId, Guid familyUserId) =>
        BookingDetailQuery().FirstOrDefaultAsync(booking =>
            booking.Id == bookingId && booking.FamilyProfile.UserId == familyUserId);

    public Task<BookingRecord?> GetBookingForCaregiverAsync(Guid bookingId, Guid caregiverUserId) =>
        BookingDetailQuery().FirstOrDefaultAsync(booking =>
            booking.Id == bookingId && booking.CaregiverProfile.UserId == caregiverUserId);

    public Task<BookingRecord?> GetBookingForParticipantAsync(Guid bookingId, Guid userId) =>
        BookingDetailQuery().FirstOrDefaultAsync(booking =>
            booking.Id == bookingId &&
            (booking.FamilyProfile.UserId == userId || booking.CaregiverProfile.UserId == userId));

    public Task<Contract?> GetContractForParticipantAsync(Guid contractId, Guid userId) =>
        ContractDetailQuery().FirstOrDefaultAsync(contract =>
            contract.Id == contractId &&
            (contract.BookingRecord.FamilyProfile.UserId == userId ||
             contract.BookingRecord.CaregiverProfile.UserId == userId));

    public Task<Contract?> GetContractForFamilyAsync(Guid contractId, Guid familyUserId) =>
        ContractDetailQuery().FirstOrDefaultAsync(contract =>
            contract.Id == contractId && contract.BookingRecord.FamilyProfile.UserId == familyUserId);

    public Task<Contract?> GetContractForCaregiverAsync(Guid contractId, Guid caregiverUserId) =>
        ContractDetailQuery().FirstOrDefaultAsync(contract =>
            contract.Id == contractId && contract.BookingRecord.CaregiverProfile.UserId == caregiverUserId);

    public async Task<(List<BookingRecord> Items, int Total)> GetBookingsForFamilyAsync(
        Guid familyUserId, int? status, int skip, int take)
    {
        var query = BookingDetailQuery().Where(booking => booking.FamilyProfile.UserId == familyUserId);
        if (status.HasValue) query = query.Where(booking => booking.Status == status.Value);
        var total = await query.CountAsync();
        var items = await query.OrderByDescending(booking => booking.CreatedAt).ThenByDescending(booking => booking.Id)
            .Skip(skip).Take(take).ToListAsync();
        return (items, total);
    }

    public async Task<(List<BookingRecord> Items, int Total)> GetBookingsForCaregiverAsync(
        Guid caregiverUserId, int? status, int skip, int take)
    {
        var query = BookingDetailQuery().Where(booking => booking.CaregiverProfile.UserId == caregiverUserId);
        if (status.HasValue) query = query.Where(booking => booking.Status == status.Value);
        var total = await query.CountAsync();
        var items = await query
            .OrderBy(booking => booking.Status == (int)BookingStatus.PendingCaregiverConfirmation ? 0 : 1)
            .ThenByDescending(booking => booking.CreatedAt).ThenByDescending(booking => booking.Id)
            .Skip(skip).Take(take).ToListAsync();
        return (items, total);
    }

    public async Task<(List<Contract> Items, int Total)> GetContractsForFamilyAsync(
        Guid familyUserId,
        int? contractStatus,
        int? bookingStatus,
        string? search,
        DateOnly? fromDate,
        DateOnly? toDate,
        int skip,
        int take)
    {
        var query = ContractListQuery()
            .Include(contract => contract.BookingRecord.Reviews.Where(review => !review.IsDeleted))
            .AsSplitQuery()
            .Where(contract => contract.BookingRecord.FamilyProfile.UserId == familyUserId);

        if (contractStatus.HasValue)
            query = query.Where(contract => contract.Status == contractStatus.Value);
        if (bookingStatus.HasValue)
            query = query.Where(contract => contract.BookingRecord.Status == bookingStatus.Value);
        if (fromDate.HasValue)
            query = query.Where(contract => contract.BookingRecord.EndDate == null || contract.BookingRecord.EndDate >= fromDate.Value);
        if (toDate.HasValue)
            query = query.Where(contract => contract.BookingRecord.StartDate <= toDate.Value);
        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim();
            query = query.Where(contract =>
                contract.BookingRecord.CareApplication.CareRequest.Title.Contains(term) ||
                contract.BookingRecord.CaregiverProfile.User.FirstName.Contains(term) ||
                contract.BookingRecord.CaregiverProfile.User.LastName.Contains(term) ||
                contract.BookingRecord.CaregiverProfile.User.Email.Contains(term));
        }

        var total = await query.CountAsync();
        var items = await query
            .OrderByDescending(contract => contract.CreatedAt)
            .ThenByDescending(contract => contract.Id)
            .Skip(skip)
            .Take(take)
            .ToListAsync();

        return (items, total);
    }

    public async Task<(List<Contract> Items, int Total)> GetContractsForCaregiverAsync(
        Guid caregiverUserId,
        int? contractStatus,
        int? bookingStatus,
        string? search,
        DateOnly? fromDate,
        DateOnly? toDate,
        int skip,
        int take)
    {
        var query = ContractListQuery()
            .Where(contract => contract.BookingRecord.CaregiverProfile.UserId == caregiverUserId);

        if (contractStatus.HasValue)
            query = query.Where(contract => contract.Status == contractStatus.Value);
        if (bookingStatus.HasValue)
            query = query.Where(contract => contract.BookingRecord.Status == bookingStatus.Value);
        if (fromDate.HasValue)
            query = query.Where(contract => contract.BookingRecord.EndDate == null || contract.BookingRecord.EndDate >= fromDate.Value);
        if (toDate.HasValue)
            query = query.Where(contract => contract.BookingRecord.StartDate <= toDate.Value);
        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim();
            query = query.Where(contract =>
                contract.BookingRecord.CareApplication.CareRequest.Title.Contains(term) ||
                contract.BookingRecord.FamilyProfile.User.FirstName.Contains(term) ||
                contract.BookingRecord.FamilyProfile.User.LastName.Contains(term) ||
                contract.BookingRecord.FamilyProfile.User.Email.Contains(term));
        }

        var total = await query.CountAsync();
        var items = await query
            .OrderByDescending(contract => contract.CreatedAt)
            .ThenByDescending(contract => contract.Id)
            .Skip(skip)
            .Take(take)
            .ToListAsync();

        return (items, total);
    }

    public Task<List<CareApplication>> GetApprovedApplicationsForFamilyAsync(Guid familyUserId) =>
        ApplicationDetailQuery()
            .Where(application =>
                application.Status == (int)CareApplicationStatus.Approved &&
                application.CareRequest.FamilyProfile.UserId == familyUserId &&
                !db.BookingRecords.Any(booking =>
                    !booking.IsDeleted &&
                    booking.CareApplication.CareRequestId == application.CareRequestId &&
                    booking.Status != (int)BookingStatus.Declined))
            .OrderByDescending(application => application.ReviewedAt ?? application.CreatedAt)
            .ToListAsync();

    public void AddBooking(BookingRecord booking) => db.BookingRecords.Add(booking);
    public void AddCareRequest(CareRequest careRequest) => db.CareRequests.Add(careRequest);
    public void AddContract(Contract contract) => db.Contracts.Add(contract);
    public void AddContractScheduleSlots(IEnumerable<ContractScheduleSlot> slots) => db.ContractScheduleSlots.AddRange(slots);
    public Task SaveChangesAsync() => db.SaveChangesAsync();

    private IQueryable<CareApplication> ApplicationDetailQuery() =>
        db.CareApplications
            .Where(application => !application.IsDeleted && !application.CareRequest.IsDeleted)
            .Include(application => application.CareRequest)
                .ThenInclude(request => request.FamilyProfile)
                    .ThenInclude(profile => profile.User)
            .Include(application => application.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .Include(application => application.BookingRecords.Where(booking => !booking.IsDeleted))
            .AsSplitQuery();

    private IQueryable<BookingRecord> BookingDetailQuery() =>
        db.BookingRecords
            .Where(booking => !booking.IsDeleted)
            .Include(booking => booking.FamilyProfile)
                .ThenInclude(profile => profile.User)
            .Include(booking => booking.CaregiverProfile)
                .ThenInclude(profile => profile.User)
            .Include(booking => booking.CareApplication)
                .ThenInclude(application => application.CareRequest)
            .Include(booking => booking.Contracts.Where(contract => !contract.IsDeleted))
                .ThenInclude(contract => contract.ContractTemplate)
            .Include(booking => booking.Contracts.Where(contract => !contract.IsDeleted))
                .ThenInclude(contract => contract.ContractScheduleSlots.Where(slot => !slot.IsDeleted))
            .AsSplitQuery();

    private IQueryable<Contract> ContractDetailQuery() =>
        db.Contracts
            .Where(contract => !contract.IsDeleted && !contract.BookingRecord.IsDeleted)
            .Include(contract => contract.ContractTemplate)
            .Include(contract => contract.ContractScheduleSlots.Where(slot => !slot.IsDeleted))
            .Include(contract => contract.BookingRecord)
                .ThenInclude(booking => booking.FamilyProfile)
                    .ThenInclude(profile => profile.User)
            .Include(contract => contract.BookingRecord)
                .ThenInclude(booking => booking.CaregiverProfile)
                    .ThenInclude(profile => profile.User)
            .Include(contract => contract.BookingRecord)
                .ThenInclude(booking => booking.CareApplication)
                    .ThenInclude(application => application.CareRequest)
            .Include(contract => contract.BookingRecord.Reviews.Where(review => !review.IsDeleted))
            .AsSplitQuery();

    // The list screens only render a compact contract summary. Loading the
    // contract body, template and schedule slots here made every list request
    // perform several unnecessary split queries.
    private IQueryable<Contract> ContractListQuery() =>
        db.Contracts
            .AsNoTracking()
            .Where(contract => !contract.IsDeleted && !contract.BookingRecord.IsDeleted)
            .Include(contract => contract.BookingRecord)
                .ThenInclude(booking => booking.FamilyProfile)
                    .ThenInclude(profile => profile.User)
            .Include(contract => contract.BookingRecord)
                .ThenInclude(booking => booking.CaregiverProfile)
                    .ThenInclude(profile => profile.User)
            .Include(contract => contract.BookingRecord)
                .ThenInclude(booking => booking.CareApplication)
                    .ThenInclude(application => application.CareRequest);
}
