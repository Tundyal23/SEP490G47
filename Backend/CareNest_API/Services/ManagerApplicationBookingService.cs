using CareNest_API.DTOs.CareApplication;
using CareNest_API.DTOs.CareRequest;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class ManagerApplicationBookingService : IManagerApplicationBookingService
{
    private readonly IManagerApplicationBookingRepository _repository;

    public ManagerApplicationBookingService(IManagerApplicationBookingRepository repository) =>
        _repository = repository;

    public Task<ManagerApplicationBookingOverviewResponse> GetOverviewAsync() =>
        _repository.GetOverviewAsync(GetCurrentDate());

    public async Task<ManagerApplicationListResponse> GetApplicationsAsync(ManagerApplicationListQuery query)
    {
        ValidateApplicationQuery(query);
        var (items, total) = await _repository.GetApplicationsAsync(query, GetCurrentDate());
        return new ManagerApplicationListResponse
        {
            Total = total,
            Page = query.Page,
            PageSize = query.PageSize,
            Items = items.Select(MapApplication).ToList()
        };
    }

    public async Task<ManagerApplicationDetailResponse?> GetApplicationDetailAsync(Guid applicationId)
    {
        var application = await _repository.GetApplicationByIdAsync(applicationId);
        if (application == null)
            return null;

        var result = MapApplication(application);
        return new ManagerApplicationDetailResponse
        {
            Id = result.Id,
            Status = result.Status,
            StatusLabel = result.StatusLabel,
            AppliedAt = result.AppliedAt,
            ReviewedAt = result.ReviewedAt,
            WithdrawnAt = result.WithdrawnAt,
            RejectionReason = result.RejectionReason,
            CareRequest = result.CareRequest,
            Family = result.Family,
            Caregiver = result.Caregiver,
            Bookings = result.Bookings,
            CaregiverVerificationStatus = application.CaregiverProfile.VerificationStatus,
            CaregiverYearsOfExperience = application.CaregiverProfile.YearsOfExperience,
            CareRequestDetail = MapCareRequestDetail(application.CareRequest),
            ElderCharacteristic = application.CareRequest.ElderProfile?.Characteristic,
            ElderCareLevel = application.CareRequest.ElderProfile?.ElderCareLevel,
            ElderSpecialNeeds = application.CareRequest.ElderProfile?.SpecialNeeds,
            ElderNotes = application.CareRequest.ElderProfile?.Notes
        };
    }

    public async Task<ManagerBookingListResponse> GetBookingsAsync(ManagerBookingListQuery query)
    {
        ValidateBookingQuery(query);
        var (items, total) = await _repository.GetBookingsAsync(query, GetCurrentDate());
        return new ManagerBookingListResponse
        {
            Total = total,
            Page = query.Page,
            PageSize = query.PageSize,
            Items = items.Select(MapBooking).ToList()
        };
    }

    public async Task<ManagerBookingDetailResponse?> GetBookingDetailAsync(Guid bookingId)
    {
        var booking = await _repository.GetBookingByIdAsync(bookingId);
        if (booking == null)
            return null;

        var result = MapBooking(booking);
        return new ManagerBookingDetailResponse
        {
            Id = result.Id,
            CareApplicationId = result.CareApplicationId,
            StartDate = result.StartDate,
            EndDate = result.EndDate,
            Status = result.Status,
            StatusLabel = result.StatusLabel,
            IsConfirmed = result.IsConfirmed,
            Lifecycle = result.Lifecycle,
            LifecycleLabel = result.LifecycleLabel,
            FamilyConfirmedAt = result.FamilyConfirmedAt,
            CaregiverConfirmedAt = result.CaregiverConfirmedAt,
            CaregiverDeclinedAt = result.CaregiverDeclinedAt,
            CaregiverDeclineReason = result.CaregiverDeclineReason,
            AgreedRate = result.AgreedRate,
            CareRequest = result.CareRequest,
            Family = result.Family,
            Caregiver = result.Caregiver,
            LatestContract = result.LatestContract,
            ContractDuration = booking.ContractDuration,
            ApplicationStatus = booking.CareApplication.Status,
            ApplicationStatusLabel = GetApplicationStatusLabel(booking.CareApplication.Status),
            ApplicationCreatedAt = booking.CareApplication.CreatedAt,
            ApplicationReviewedAt = booking.CareApplication.ReviewedAt
        };
    }

    private static void ValidateApplicationQuery(ManagerApplicationListQuery query)
    {
        if (query.Status.HasValue && !Enum.IsDefined(typeof(CareApplicationStatus), query.Status.Value))
            throw new ArgumentException("Trạng thái đơn ứng tuyển không hợp lệ.");
        if (query.FromDateUtc.HasValue && query.ToDateUtc.HasValue && query.FromDateUtc > query.ToDateUtc)
            throw new ArgumentException("Từ ngày phải nhỏ hơn hoặc bằng đến ngày.");

        NormalizePagination(query.Page, query.PageSize, (page, pageSize) =>
        {
            query.Page = page;
            query.PageSize = pageSize;
        });
    }

    private static void ValidateBookingQuery(ManagerBookingListQuery query)
    {
        if (query.StartFrom.HasValue && query.StartTo.HasValue && query.StartFrom > query.StartTo)
            throw new ArgumentException("Ngày bắt đầu từ phải nhỏ hơn hoặc bằng ngày bắt đầu đến.");

        if (!string.IsNullOrWhiteSpace(query.Lifecycle) &&
            query.Lifecycle.Trim().ToLowerInvariant() is not ("pendingconfirmation" or "pending_confirmation" or "declined" or "upcoming" or "active" or "completed"))
        {
            throw new ArgumentException("Lifecycle không hợp lệ. Dùng pending_confirmation, declined, upcoming, active hoặc completed.");
        }

        NormalizePagination(query.Page, query.PageSize, (page, pageSize) =>
        {
            query.Page = page;
            query.PageSize = pageSize;
        });
    }

    private static void NormalizePagination(int page, int pageSize, Action<int, int> assign)
    {
        assign(Math.Max(page, 1), Math.Clamp(pageSize, 1, 100));
    }

    private static ManagerApplicationListItemResponse MapApplication(CareApplication application) => new()
    {
        Id = application.Id,
        Status = application.Status,
        StatusLabel = GetApplicationStatusLabel(application.Status),
        AppliedAt = application.CreatedAt,
        ReviewedAt = application.ReviewedAt,
        WithdrawnAt = application.WithdrawnAt,
        RejectionReason = application.RejectionReason,
        CareRequest = MapCareRequest(application.CareRequest),
        Family = MapPerson(application.CareRequest.FamilyProfile.User),
        Caregiver = MapPerson(application.CaregiverProfile.User),
        Bookings = application.BookingRecords
            .Where(booking => !booking.IsDeleted)
            .OrderByDescending(booking => booking.CreatedAt)
            .Select(MapBookingSummary)
            .ToList()
    };

    private static ManagerBookingListItemResponse MapBooking(BookingRecord booking)
    {
        var (lifecycle, lifecycleLabel) = GetBookingLifecycle(booking, GetCurrentDate());
        return new ManagerBookingListItemResponse
        {
            Id = booking.Id,
            CareApplicationId = booking.CareApplicationId,
            StartDate = booking.StartDate,
            EndDate = booking.EndDate,
            Status = booking.Status,
            StatusLabel = GetBookingStatusLabel(booking.Status),
            IsConfirmed = booking.Status == (int)BookingStatus.Confirmed,
            Lifecycle = lifecycle,
            LifecycleLabel = lifecycleLabel,
            FamilyConfirmedAt = booking.FamilyConfirmedAt,
            CaregiverConfirmedAt = booking.CaregiverConfirmedAt,
            CaregiverDeclinedAt = booking.CaregiverDeclinedAt,
            CaregiverDeclineReason = booking.CaregiverDeclineReason,
            AgreedRate = booking.AgreedRate,
            CareRequest = MapCareRequest(booking.CareApplication.CareRequest),
            Family = MapPerson(booking.FamilyProfile.User),
            Caregiver = MapPerson(booking.CaregiverProfile.User),
            LatestContract = MapLatestContract(booking.Contracts)
        };
    }

    private static ManagerBookingSummaryResponse MapBookingSummary(BookingRecord booking)
    {
        var (lifecycle, lifecycleLabel) = GetBookingLifecycle(booking, GetCurrentDate());
        return new ManagerBookingSummaryResponse
        {
            Id = booking.Id,
            StartDate = booking.StartDate,
            EndDate = booking.EndDate,
            Status = booking.Status,
            StatusLabel = GetBookingStatusLabel(booking.Status),
            IsConfirmed = booking.Status == (int)BookingStatus.Confirmed,
            Lifecycle = lifecycle,
            LifecycleLabel = lifecycleLabel,
            FamilyConfirmedAt = booking.FamilyConfirmedAt,
            CaregiverConfirmedAt = booking.CaregiverConfirmedAt,
            CaregiverDeclinedAt = booking.CaregiverDeclinedAt,
            CaregiverDeclineReason = booking.CaregiverDeclineReason,
            AgreedRate = booking.AgreedRate,
            LatestContract = MapLatestContract(booking.Contracts)
        };
    }

    private static ManagerCareRequestReferenceResponse MapCareRequest(CareRequest request) => new()
    {
        Id = request.Id,
        Title = request.Title,
        City = request.City,
        District = request.District,
        Location = request.Location
    };

    private static ManagerCareRequestDetailResponse MapCareRequestDetail(CareRequest request) => new()
    {
        Description = request.Description,
        CareType = request.CareType,
        RateMin = request.RateMin,
        RateMax = request.RateMax,
        RateType = request.RateType,
        RateNegotiable = request.RateNegotiable,
        NumberOfElders = request.NumberOfElders,
        MinCaregiverAge = request.MinCaregiverAge,
        MaxCaregiverAge = request.MaxCaregiverAge,
        PublishedAt = request.PublishedAt,
        ExpiresAt = request.ExpiresAt,
        ScheduleSlots = request.CareScheduleRequirements
            .Where(slot => !slot.IsDeleted)
            .OrderBy(slot => slot.DayOfWeek).ThenBy(slot => slot.TimeSlot)
            .Select(slot => new CareRequestScheduleSlotResponse
            {
                DayOfWeek = slot.DayOfWeek,
                TimeSlot = slot.TimeSlot,
                IsRequired = slot.IsRequired
            }).ToList(),
        Requirements = request.CareRequirements
            .Where(requirement => !requirement.IsDeleted)
            .OrderBy(requirement => requirement.Skill.Name)
            .Select(requirement => new CareRequestSkillResponse
            {
                SkillId = requirement.SkillId,
                SkillName = requirement.Skill.Name,
                IsRequired = requirement.IsRequired,
                MinProficiencyLevel = requirement.MinProficiencyLevel
            }).ToList()
    };

    private static ManagerPersonResponse MapPerson(User user) => new()
    {
        UserId = user.Id,
        FullName = $"{user.FirstName} {user.LastName}".Trim(),
        Email = user.Email,
        PhoneNumber = user.PhoneNumber
    };

    private static ManagerContractSummaryResponse? MapLatestContract(IEnumerable<Contract> contracts)
    {
        var contract = contracts.Where(contract => !contract.IsDeleted)
            .OrderByDescending(contract => contract.CreatedAt)
            .FirstOrDefault();
        return contract == null
            ? null
            : new ManagerContractSummaryResponse
            {
                Id = contract.Id,
                Status = contract.Status,
                SignedByFamily = contract.SignedByFamily,
                FamilySignedAt = contract.FamilySignedAt,
                SignedByCaregiver = contract.SignedByCaregiver,
                CaregiverSignedAt = contract.CaregiverSignedAt,
                SignedAt = contract.SignedAt
            };
    }

    private static (string Lifecycle, string Label) GetBookingLifecycle(BookingRecord booking, DateOnly currentDate)
    {
        if (booking.Status == (int)BookingStatus.Declined)
            return ("declined", "Đã bị từ chối");
        if (booking.Status == (int)BookingStatus.PendingCaregiverConfirmation)
            return ("pending_confirmation", "Chờ xác nhận");
        if (booking.StartDate > currentDate)
            return ("upcoming", "Sắp diễn ra");
        if (booking.EndDate.HasValue && booking.EndDate.Value < currentDate)
            return ("completed", "Đã hoàn thành");
        return ("active", "Đang chăm sóc");
    }

    private static string GetApplicationStatusLabel(int status) => status switch
    {
        (int)CareApplicationStatus.Pending => "Đang chờ duyệt",
        (int)CareApplicationStatus.Approved => "Đã được chấp nhận",
        (int)CareApplicationStatus.Rejected => "Đã bị từ chối",
        (int)CareApplicationStatus.Withdrawn => "Đã hủy",
        _ => "Không xác định"
    };

    private static string GetBookingStatusLabel(int status) => status switch
    {
        (int)BookingStatus.PendingCaregiverConfirmation => "Chờ Caregiver xác nhận",
        (int)BookingStatus.Confirmed => "Đã xác nhận",
        (int)BookingStatus.Declined => "Đã từ chối",
        _ => "Không xác định"
    };

    private static DateOnly GetCurrentDate() => DateOnly.FromDateTime(DateTime.UtcNow);
}
