using CareNest_API.DTOs.Booking;
using CareNest_API.DTOs.Communication;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class BookingService(
    IBookingRepository repository,
    INotificationService notificationService,
    ICommunicationService communicationService,
    IAvatarUrlResolver avatarUrlResolver,
    IContractPdfRenderer contractPdfRenderer,
    ILogger<BookingService> logger) : IBookingService
{
    public async Task<IReadOnlyList<ApprovedApplicationForBookingResponse>> GetApprovedApplicationsAsync(Guid familyUserId)
    {
        await RequireFamilyAsync(familyUserId);
        var applications = await repository.GetApprovedApplicationsForFamilyAsync(familyUserId);
        return applications.Select(application => new ApprovedApplicationForBookingResponse
        {
            CareApplicationId = application.Id,
            CareRequestId = application.CareRequestId,
            CareRequestTitle = application.CareRequest.Title,
            RateMin = application.CareRequest.RateMin,
            RateMax = application.CareRequest.RateMax,
            RateType = application.CareRequest.RateType,
            RateNegotiable = application.CareRequest.RateNegotiable,
            Caregiver = MapParty(application.CaregiverProfile)
        }).ToList();
    }

    public async Task<BookingResponse> CreateAsync(Guid familyUserId, CreateBookingRequest request)
    {
        Guid notificationId = Guid.Empty;
        Guid messageId = Guid.Empty;
        var createdNew = false;
        var booking = await repository.WithFamilyBookingLockAsync(familyUserId, async () =>
        {
            await RequireFamilyAsync(familyUserId);
            var application = await repository.GetApprovedApplicationForFamilyAsync(request.CareApplicationId, familyUserId)
                ?? throw new KeyNotFoundException("Không tìm thấy đơn ứng tuyển đã được duyệt của Family hiện tại.");

            var existing = await repository.GetActiveBookingForCareRequestAsync(application.CareRequestId);
            if (existing != null)
            {
                if (existing.CareApplicationId == application.Id &&
                    BookingTermsMatch(existing, request.StartDate, request.EndDate,
                        request.AgreedRate, request.ScheduleSlots))
                    return existing;
                throw new InvalidOperationException("Yêu cầu chăm sóc này đã có booking đang chờ hoặc đã được xác nhận.");
            }

            var created = await CreateForApprovedApplicationAsync(
                familyUserId,
                application,
                request.StartDate,
                request.EndDate,
                request.AgreedRate,
                request.ScheduleSlots);
            (notificationId, messageId) = await PersistBookingCreatedEventsAsync(created, familyUserId);
            createdNew = true;
            return created;
        });
        var response = MapBooking(booking, familyUserId);
        if (createdNew)
            await PublishBookingCreatedEventsBestEffortAsync(booking, notificationId, messageId);
        return response;
    }

    public async Task<BookingResponse> CreateDirectHireAsync(
        Guid familyUserId,
        Guid contactRequestId,
        CreateDirectHireBookingRequest request)
    {
        Guid notificationId = Guid.Empty;
        Guid messageId = Guid.Empty;
        var createdNew = false;
        var booking = await repository.WithFamilyBookingLockAsync(familyUserId, async () =>
        {
            var (created, isNew) = await CreateDirectHireCoreAsync(familyUserId, contactRequestId, request);
            if (isNew)
            {
                (notificationId, messageId) = await PersistBookingCreatedEventsAsync(created, familyUserId);
                createdNew = true;
            }
            return created;
        });
        var response = MapBooking(booking, familyUserId);
        if (createdNew)
            await PublishBookingCreatedEventsBestEffortAsync(booking, notificationId, messageId);
        return response;
    }

    private async Task<(BookingRecord Booking, bool IsNew)> CreateDirectHireCoreAsync(
        Guid familyUserId,
        Guid contactRequestId,
        CreateDirectHireBookingRequest request)
    {
        var family = await RequireFamilyAsync(familyUserId);
        var contactRequest = await repository.GetAcceptedContactRequestForFamilyAsync(contactRequestId, familyUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu liên hệ đã được chấp thuận của Family hiện tại.");
        var elder = await repository.GetElderProfileForFamilyAsync(request.ElderProfileId, family.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy người cao tuổi thuộc Family hiện tại.");

        if (request.CareType is < 1 or > 10)
            throw new ArgumentException("Loại chăm sóc không hợp lệ.");
        if (request.AgreedRate is not > 0)
            throw new ArgumentException("Vui lòng nhập mức giá đã thỏa thuận lớn hơn 0.");
        ValidateScheduleSlots(request.ScheduleSlots);
        var existing = await repository.GetActiveBookingForPairAsync(family.Id, contactRequest.CaregiverProfileId);
        if (existing != null)
        {
            var existingRequest = existing.CareApplication.CareRequest;
            if (existingRequest.ModerationNote == SystemCareRequestMarkers.DirectHire &&
                existingRequest.ElderProfileId == elder.Id &&
                existingRequest.CareType == request.CareType &&
                existingRequest.Description == NormalizeDirectHireDescription(request.Description, contactRequest.Message) &&
                BookingTermsMatch(existing, request.StartDate, request.EndDate,
                    request.AgreedRate, request.ScheduleSlots))
                return (existing, false);
            throw new InvalidOperationException(
                "Family và Caregiver này đang có một booking chờ xác nhận hoặc đã được xác nhận.");
        }

        var now = DateTime.UtcNow;
        var careRequest = new CareRequest
        {
            Id = Guid.NewGuid(),
            FamilyProfileId = family.Id,
            ElderProfileId = elder.Id,
            Title = "Thuê người chăm sóc trực tiếp",
            Description = NormalizeDirectHireDescription(request.Description, contactRequest.Message),
            CareType = request.CareType,
            RateMin = request.AgreedRate,
            RateMax = request.AgreedRate,
            RateType = contactRequest.CaregiverProfile.RateType,
            RateNegotiable = false,
            NumberOfElders = family.NumberOfElders is > 0 ? family.NumberOfElders : 1,
            Location = family.User.Address,
            City = family.User.City,
            District = family.User.District,
            Latitude = family.User.Latitude,
            Longitude = family.User.Longitude,
            Status = (int)CareRequestStatus.Hidden,
            ModerationStatus = (int)CareRequestModerationStatus.Approved,
            ModerationNote = SystemCareRequestMarkers.DirectHire,
            ModeratedAt = now,
            ClosedAt = now,
            CreatedAt = now,
            CreatedBy = familyUserId,
            IsDeleted = false,
            FamilyProfile = family,
            ElderProfile = elder
        };
        var application = new CareApplication
        {
            Id = Guid.NewGuid(),
            CareRequestId = careRequest.Id,
            CaregiverProfileId = contactRequest.CaregiverProfileId,
            Status = (int)CareApplicationStatus.Approved,
            ReviewedAt = now,
            CreatedAt = now,
            CreatedBy = familyUserId,
            UpdatedAt = now,
            UpdatedBy = familyUserId,
            IsDeleted = false,
            CareRequest = careRequest,
            CaregiverProfile = contactRequest.CaregiverProfile
        };
        careRequest.CareApplications.Add(application);
        repository.AddCareRequest(careRequest);

        var booking = await CreateForApprovedApplicationAsync(
            familyUserId,
            application,
            request.StartDate,
            request.EndDate,
            request.AgreedRate,
            request.ScheduleSlots);
        return (booking, true);
    }

    private async Task<BookingRecord> CreateForApprovedApplicationAsync(
        Guid familyUserId,
        CareApplication application,
        DateOnly startDate,
        DateOnly endDate,
        decimal? agreedRate,
        IReadOnlyCollection<ContractScheduleSlotRequest> scheduleSlots)
    {
        ValidateBookingTerms(application.CareRequest, startDate, endDate, agreedRate);
        ValidateScheduleSlots(scheduleSlots);
        var template = await repository.GetDefaultActiveContractTemplateAsync()
            ?? throw new InvalidOperationException("Hệ thống chưa có Contract Template đang hoạt động.");
        var now = DateTime.UtcNow;
        var booking = new BookingRecord
        {
            Id = Guid.NewGuid(),
            CareApplicationId = application.Id,
            FamilyProfileId = application.CareRequest.FamilyProfileId,
            CaregiverProfileId = application.CaregiverProfileId,
            StartDate = startDate,
            EndDate = endDate,
            ContractDuration = CalculateDuration(startDate, endDate),
            AgreedRate = agreedRate,
            Status = (int)BookingStatus.PendingCaregiverConfirmation,
            FamilyConfirmedAt = now,
            ContractTemplateId = template.Id,
            CreatedAt = now,
            CreatedBy = familyUserId,
            IsDeleted = false,
            CareApplication = application,
            FamilyProfile = application.CareRequest.FamilyProfile,
            CaregiverProfile = application.CaregiverProfile,
            ContractTemplate = template
        };
        var contract = new Contract
        {
            Id = Guid.NewGuid(),
            BookingRecordId = booking.Id,
            ContractTemplateId = template.Id,
            FamilyNameSnapshot = GetFullName(booking.FamilyProfile.User),
            CaregiverNameSnapshot = GetFullName(booking.CaregiverProfile.User),
            StartDateSnapshot = booking.StartDate,
            EndDateSnapshot = booking.EndDate,
            AgreedRateSnapshot = booking.AgreedRate,
            RateTypeSnapshot = application.CareRequest.RateType,
            SignedByFamily = true,
            SignedByCaregiver = false,
            FamilySignedAt = now,
            Status = (int)ContractStatus.PendingSignatures,
            CreatedAt = now,
            CreatedBy = familyUserId,
            IsDeleted = false,
            BookingRecord = booking,
            ContractTemplate = template
        };
        foreach (var slot in CreateScheduleSlots(contract.Id, scheduleSlots, familyUserId, now))
            contract.ContractScheduleSlots.Add(slot);
        contract.ContractContent = RenderContractContent(template.Content, contract, booking, application.CareRequest, contract.ContractScheduleSlots);
        booking.Contracts.Add(contract);
        repository.AddBooking(booking);
        await repository.SaveChangesAsync();

        return booking;
    }

    private async Task<(Guid NotificationId, Guid MessageId)> PersistBookingCreatedEventsAsync(
        BookingRecord booking, Guid familyUserId)
    {
        var application = booking.CareApplication;
        var contract = GetCurrentContract(booking)
            ?? throw new InvalidOperationException("Không tìm thấy Care Agreement vừa tạo.");
        var notificationId = await notificationService.SaveNotificationAsync(
            application.CaregiverProfile.UserId,
            "Bạn có booking cần xác nhận",
            $"{GetFullName(application.CareRequest.FamilyProfile.User)} đã gửi booking cho yêu cầu chăm sóc \"{application.CareRequest.Title}\".",
            NotificationTypes.BookingConfirmationRequested,
            booking.Id,
            "BookingRecord",
            familyUserId);
        var messageId = await PersistContractOfferMessageAsync(
            familyUserId,
            application.CaregiverProfile.UserId,
            contract);
        return (notificationId, messageId);
    }

    private async Task PublishBookingCreatedEventsBestEffortAsync(
        BookingRecord booking, Guid notificationId, Guid messageId)
    {
        try
        {
            await notificationService.PublishPersistedNotificationAsync(
                booking.CaregiverProfile.UserId, notificationId);
        }
        catch (Exception exception)
        {
            logger.LogWarning(exception,
                "Booking {BookingId} was created, but notification {NotificationId} could not be published.",
                booking.Id, notificationId);
        }

        try
        {
            await communicationService.BroadcastPersistedMessageAsync(messageId);
        }
        catch (Exception exception)
        {
            logger.LogWarning(exception,
                "Booking {BookingId} was created, but message {MessageId} could not be broadcast.",
                booking.Id, messageId);
        }
    }

    public async Task<BookingResponse> UpdateAsync(Guid familyUserId, Guid bookingId, UpdateBookingRequest request)
    {
        var booking = await repository.GetBookingForFamilyAsync(bookingId, familyUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy booking.");
        if ((BookingStatus)booking.Status != BookingStatus.PendingCaregiverConfirmation || booking.CaregiverConfirmedAt.HasValue)
            throw new InvalidOperationException("Chỉ có thể sửa booking khi Caregiver chưa phản hồi.");

        ValidateBookingTerms(booking.CareApplication.CareRequest, request.StartDate, request.EndDate, request.AgreedRate);
        ValidateScheduleSlots(request.ScheduleSlots);
        var contract = GetCurrentContract(booking)
            ?? throw new InvalidOperationException("Không tìm thấy Care Agreement của booking.");
        if (contract.SignedByCaregiver)
            throw new InvalidOperationException("Không thể sửa booking sau khi Caregiver đã xác nhận điều khoản hợp đồng.");

        var now = DateTime.UtcNow;
        booking.StartDate = request.StartDate;
        booking.EndDate = request.EndDate;
        booking.ContractDuration = CalculateDuration(request.StartDate, request.EndDate);
        booking.AgreedRate = request.AgreedRate;
        contract.FamilyNameSnapshot = GetFullName(booking.FamilyProfile.User);
        contract.CaregiverNameSnapshot = GetFullName(booking.CaregiverProfile.User);
        contract.StartDateSnapshot = booking.StartDate;
        contract.EndDateSnapshot = booking.EndDate;
        contract.AgreedRateSnapshot = booking.AgreedRate;
        contract.RateTypeSnapshot = booking.CareApplication.CareRequest.RateType;
        booking.UpdatedAt = now;
        booking.UpdatedBy = familyUserId;
        foreach (var slot in contract.ContractScheduleSlots.Where(slot => !slot.IsDeleted))
        {
            slot.IsDeleted = true;
            slot.UpdatedAt = now;
            slot.UpdatedBy = familyUserId;
        }
        var newSlots = CreateScheduleSlots(contract.Id, request.ScheduleSlots, familyUserId, now);
        repository.AddContractScheduleSlots(newSlots);
        foreach (var slot in newSlots)
            contract.ContractScheduleSlots.Add(slot);
        contract.ContractContent = RenderContractContent(contract.ContractTemplate?.Content
            ?? throw new InvalidOperationException("Không tìm thấy Contract Template của booking."), contract, booking, booking.CareApplication.CareRequest,
            contract.ContractScheduleSlots.Where(slot => !slot.IsDeleted));
        contract.SignedByFamily = true;
        contract.FamilySignedAt = now;
        contract.UpdatedAt = now;
        contract.UpdatedBy = familyUserId;
        await repository.SaveChangesAsync();

        return MapBooking(booking, familyUserId);
    }

    public async Task<BookingResponse> RespondAsync(Guid caregiverUserId, Guid bookingId, RespondBookingRequest request)
    {
        var booking = await repository.GetBookingForCaregiverAsync(bookingId, caregiverUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy booking.");
        if ((BookingStatus)booking.Status != BookingStatus.PendingCaregiverConfirmation)
            throw new InvalidOperationException("Booking này đã được xử lý.");
        if (!request.Accept && string.IsNullOrWhiteSpace(request.DeclineReason))
            throw new ArgumentException("Vui lòng nhập lý do từ chối booking.");

        var now = DateTime.UtcNow;
        var contract = GetCurrentContract(booking)
            ?? throw new InvalidOperationException("Không tìm thấy Care Agreement của booking.");
        if (request.Accept)
        {
            ConfirmCareAgreement(booking, contract, caregiverUserId, now);
        }
        else
        {
            booking.UpdatedAt = now;
            booking.UpdatedBy = caregiverUserId;
            booking.Status = (int)BookingStatus.Declined;
            booking.CaregiverDeclinedAt = now;
            booking.CaregiverDeclineReason = request.DeclineReason!.Trim();
            contract.Status = (int)ContractStatus.Cancelled;
            contract.UpdatedAt = now;
            contract.UpdatedBy = caregiverUserId;
        }

        await repository.SaveChangesAsync();
        var familyUserId = booking.FamilyProfile.UserId;
        if (request.Accept)
        {
            await NotifyCareAgreementFullySignedAsync(booking, contract, caregiverUserId);
        }
        else
        {
            await notificationService.createNotification(
                familyUserId,
                "Caregiver đã từ chối booking",
                $"{GetFullName(booking.CaregiverProfile.User)} đã từ chối booking. Lý do: {booking.CaregiverDeclineReason}",
                NotificationTypes.BookingDeclined,
                booking.Id,
                "BookingRecord",
                caregiverUserId);
        }

        return MapBooking(booking, caregiverUserId);
    }

    public async Task<BookingListResponse> GetForFamilyAsync(Guid familyUserId, BookingListQuery query)
    {
        await RequireFamilyAsync(familyUserId);
        var (page, pageSize, status) = ValidateListQuery(query);
        var (items, total) = await repository.GetBookingsForFamilyAsync(familyUserId, status, (page - 1) * pageSize, pageSize);
        return new BookingListResponse { Items = items.Select(item => MapBooking(item, familyUserId)).ToList(), Total = total, Page = page, PageSize = pageSize };
    }

    public async Task<BookingListResponse> GetForCaregiverAsync(Guid caregiverUserId, BookingListQuery query)
    {
        await RequireCaregiverAsync(caregiverUserId);
        var (page, pageSize, status) = ValidateListQuery(query);
        var (items, total) = await repository.GetBookingsForCaregiverAsync(caregiverUserId, status, (page - 1) * pageSize, pageSize);
        return new BookingListResponse { Items = items.Select(item => MapBooking(item, caregiverUserId)).ToList(), Total = total, Page = page, PageSize = pageSize };
    }

    public async Task<FamilyCareAgreementListResponse> GetFamilyCareAgreementsAsync(Guid familyUserId, FamilyCareAgreementListQuery query)
    {
        await RequireFamilyAsync(familyUserId);
        var (page, pageSize, contractStatus, bookingStatus, search, fromDate, toDate) = ValidateFamilyCareAgreementListQuery(query);
        var (items, total) = await repository.GetContractsForFamilyAsync(
            familyUserId,
            contractStatus,
            bookingStatus,
            search,
            fromDate,
            toDate,
            (page - 1) * pageSize,
            pageSize);

        return new FamilyCareAgreementListResponse
        {
            Items = items.Select(contract => MapFamilyCareAgreementListItem(contract, familyUserId)).ToList(),
            Total = total,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<FamilyCareAgreementDetailResponse> GetFamilyCareAgreementDetailAsync(Guid familyUserId, Guid contractId)
    {
        await RequireFamilyAsync(familyUserId);
        var contract = await repository.GetContractForFamilyAsync(contractId, familyUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy Care Agreement.");
        return MapFamilyCareAgreementDetail(contract, familyUserId);
    }

    public async Task<CaregiverCareAgreementListResponse> GetCaregiverCareAgreementsAsync(
        Guid caregiverUserId,
        CaregiverCareAgreementListQuery query)
    {
        await RequireCaregiverAsync(caregiverUserId);
        var (page, pageSize, contractStatus, bookingStatus, search, fromDate, toDate) = ValidateCareAgreementListQuery(
            query.Status,
            query.BookingStatus,
            query.Search,
            query.FromDate,
            query.ToDate,
            query.Page,
            query.PageSize);
        var (items, total) = await repository.GetContractsForCaregiverAsync(
            caregiverUserId,
            contractStatus,
            bookingStatus,
            search,
            fromDate,
            toDate,
            (page - 1) * pageSize,
            pageSize);

        return new CaregiverCareAgreementListResponse
        {
            Items = items.Select(contract => MapCaregiverCareAgreementListItem(contract, caregiverUserId)).ToList(),
            Total = total,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<CaregiverCareAgreementDetailResponse> GetCaregiverCareAgreementDetailAsync(
        Guid caregiverUserId,
        Guid contractId)
    {
        await RequireCaregiverAsync(caregiverUserId);
        var contract = await repository.GetContractForCaregiverAsync(contractId, caregiverUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy Care Agreement.");
        return MapCaregiverCareAgreementDetail(contract, caregiverUserId);
    }

    public async Task<BookingResponse> GetDetailAsync(Guid userId, Guid bookingId)
    {
        var booking = await repository.GetBookingForParticipantAsync(bookingId, userId)
            ?? throw new KeyNotFoundException("Không tìm thấy booking.");
        return MapBooking(booking, userId);
    }

    public async Task<CareAgreementResponse> GetCareAgreementAsync(Guid userId, Guid bookingId)
    {
        var booking = await repository.GetBookingForParticipantAsync(bookingId, userId)
            ?? throw new KeyNotFoundException("Không tìm thấy booking.");
        var contract = GetCurrentContract(booking)
            ?? throw new KeyNotFoundException("Không tìm thấy Care Agreement.");
        return MapContract(contract, booking, userId);
    }

    public async Task<CareAgreementResponse> SignCareAgreementAsync(Guid userId, Guid contractId)
    {
        await RequireCaregiverAsync(userId);
        var contract = await repository.GetContractForCaregiverAsync(contractId, userId)
            ?? throw new KeyNotFoundException("Không tìm thấy Care Agreement.");
        var booking = contract.BookingRecord;
        if ((BookingStatus)booking.Status != BookingStatus.PendingCaregiverConfirmation ||
            (ContractStatus)contract.Status != ContractStatus.PendingSignatures ||
            !contract.SignedByFamily || contract.SignedByCaregiver)
            throw new InvalidOperationException("Care Agreement này không còn ở trạng thái chờ bạn ký.");

        ConfirmCareAgreement(booking, contract, userId, DateTime.UtcNow);
        await repository.SaveChangesAsync();
        await NotifyCareAgreementFullySignedAsync(booking, contract, userId);
        return MapContract(contract, booking, userId);
    }

    public async Task<(byte[] Content, string FileName)> DownloadCareAgreementPdfAsync(Guid userId, Guid contractId)
    {
        var contract = await repository.GetContractForParticipantAsync(contractId, userId)
            ?? throw new KeyNotFoundException("Không tìm thấy Care Agreement.");
        if ((ContractStatus)contract.Status != ContractStatus.FullySigned ||
            !contract.SignedByFamily || !contract.SignedByCaregiver)
        {
            throw new InvalidOperationException("Chỉ có thể tải PDF sau khi Caregiver đã xác nhận toàn bộ điều khoản hợp đồng.");
        }

        return contractPdfRenderer.Generate(contract);
    }

    private async Task<FamilyProfile> RequireFamilyAsync(Guid userId) =>
        await repository.GetFamilyProfileAsync(userId)
        ?? throw new InvalidOperationException("Tài khoản chưa hoàn tất hồ sơ Family.");

    private async Task<CaregiverProfile> RequireCaregiverAsync(Guid userId) =>
        await repository.GetCaregiverProfileAsync(userId)
        ?? throw new InvalidOperationException("Tài khoản chưa hoàn tất hồ sơ Caregiver.");

    private static void ValidateBookingTerms(CareRequest careRequest, DateOnly startDate, DateOnly endDate, decimal? agreedRate)
    {
        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        if (startDate < today) throw new ArgumentException("Ngày bắt đầu booking không được ở quá khứ.");
        if (endDate < startDate) throw new ArgumentException("Ngày kết thúc phải sau hoặc bằng ngày bắt đầu.");
        if (agreedRate.HasValue && agreedRate <= 0) throw new ArgumentException("Mức giá thỏa thuận phải lớn hơn 0.");

        if (!careRequest.RateNegotiable && (careRequest.RateMin.HasValue || careRequest.RateMax.HasValue))
        {
            if (!agreedRate.HasValue) throw new ArgumentException("Vui lòng nhập mức giá đã thỏa thuận.");
            if (careRequest.RateMin.HasValue && agreedRate.Value < careRequest.RateMin.Value ||
                careRequest.RateMax.HasValue && agreedRate.Value > careRequest.RateMax.Value)
            {
                throw new ArgumentException("Mức giá thỏa thuận phải nằm trong khoảng giá của yêu cầu chăm sóc.");
            }
        }
    }

    private static (int Page, int PageSize, int? Status) ValidateListQuery(BookingListQuery query)
    {
        if (query.Status.HasValue && !Enum.IsDefined(typeof(BookingStatus), query.Status.Value))
            throw new ArgumentException("Trạng thái booking không hợp lệ.");
        return (Math.Max(1, query.Page), Math.Clamp(query.PageSize, 1, 100), query.Status);
    }

    private static (int Page, int PageSize, int? ContractStatus, int? BookingStatus, string? Search, DateOnly? FromDate, DateOnly? ToDate)
        ValidateFamilyCareAgreementListQuery(FamilyCareAgreementListQuery query)
        => ValidateCareAgreementListQuery(
            query.Status,
            query.BookingStatus,
            query.Search,
            query.FromDate,
            query.ToDate,
            query.Page,
            query.PageSize);

    private static (int Page, int PageSize, int? ContractStatus, int? BookingStatus, string? Search, DateOnly? FromDate, DateOnly? ToDate)
        ValidateCareAgreementListQuery(
            int? status,
            int? bookingStatus,
            string? search,
            DateOnly? fromDate,
            DateOnly? toDate,
            int page,
            int pageSize)
    {
        if (status.HasValue && !Enum.IsDefined(typeof(ContractStatus), status.Value))
            throw new ArgumentException("Trạng thái Care Agreement không hợp lệ.");
        if (bookingStatus.HasValue && !Enum.IsDefined(typeof(BookingStatus), bookingStatus.Value))
            throw new ArgumentException("Trạng thái booking không hợp lệ.");
        if (fromDate.HasValue && toDate.HasValue && fromDate > toDate)
            throw new ArgumentException("Ngày bắt đầu lọc không được sau ngày kết thúc lọc.");

        return (
            Math.Max(1, page),
            Math.Clamp(pageSize, 1, 100),
            status,
            bookingStatus,
            string.IsNullOrWhiteSpace(search) ? null : search.Trim(),
            fromDate,
            toDate);
    }

    private static int CalculateDuration(DateOnly startDate, DateOnly endDate) => endDate.DayNumber - startDate.DayNumber + 1;

    private static Contract? GetCurrentContract(BookingRecord booking) => booking.Contracts
        .Where(contract => !contract.IsDeleted)
        .OrderByDescending(contract => contract.CreatedAt)
        .FirstOrDefault();

    private static bool BookingTermsMatch(
        BookingRecord booking, DateOnly startDate, DateOnly endDate,
        decimal? agreedRate, IReadOnlyCollection<ContractScheduleSlotRequest> requestedSlots)
    {
        if (booking.StartDate != startDate || booking.EndDate != endDate ||
            booking.AgreedRate != agreedRate)
            return false;

        var contract = GetCurrentContract(booking);
        if (contract == null)
            return false;
        var savedSlots = contract.ContractScheduleSlots
            .Where(slot => !slot.IsDeleted)
            .Select(slot => (slot.DayOfWeek, slot.TimeSlot))
            .ToHashSet();
        return savedSlots.Count == requestedSlots.Count &&
            savedSlots.SetEquals(requestedSlots.Select(slot => (slot.DayOfWeek, slot.TimeSlot)));
    }

    private static IReadOnlyList<ContractScheduleSlot> CreateScheduleSlots(
        Guid contractId,
        IEnumerable<ContractScheduleSlotRequest> scheduleSlots,
        Guid familyUserId,
        DateTime now) => scheduleSlots.Select(slot => new ContractScheduleSlot
    {
        Id = Guid.NewGuid(),
        ContractId = contractId,
        DayOfWeek = slot.DayOfWeek,
        TimeSlot = slot.TimeSlot,
        CreatedAt = now,
        CreatedBy = familyUserId,
        IsDeleted = false
    }).ToList();

    private static void ValidateScheduleSlots(IReadOnlyCollection<ContractScheduleSlotRequest> scheduleSlots)
    {
        if (scheduleSlots.Count == 0)
            throw new ArgumentException("Vui lòng chọn ít nhất một ca làm việc cho hợp đồng.");
        if (scheduleSlots.Any(slot => slot.DayOfWeek is < 0 or > 6 || slot.TimeSlot is < 0 or > 3))
            throw new ArgumentException("Lịch làm việc chứa ngày hoặc khung giờ không hợp lệ.");
        if (scheduleSlots.GroupBy(slot => new { slot.DayOfWeek, slot.TimeSlot }).Any(group => group.Count() > 1))
            throw new ArgumentException("Lịch làm việc không được chứa ca bị trùng lặp.");
    }

    private static string NormalizeDirectHireDescription(string? description, string? contactMessage)
    {
        var value = string.IsNullOrWhiteSpace(description) ? contactMessage : description;
        value = value?.Trim();
        if (string.IsNullOrWhiteSpace(value) || value.Length < 10)
            value = "Thuê người chăm sóc trực tiếp sau khi hai bên đã kết nối.";
        if (value.Length > 2000)
            throw new ArgumentException("Mô tả thuê trực tiếp không được vượt quá 2000 ký tự.");
        return value;
    }

    private static string RenderContractContent(
        string templateContent,
        Contract contract,
        BookingRecord booking,
        CareRequest request,
        IEnumerable<ContractScheduleSlot> scheduleSlots)
    {
        if (ContractTemplateContentValidator.Validate(templateContent) is { } contentError)
            throw new InvalidOperationException($"Contract Template không hợp lệ: {contentError}");

        var scheduleText = FormatSchedule(scheduleSlots);
        var hasSchedulePlaceholder = templateContent.Contains("{{WorkSchedule}}", StringComparison.OrdinalIgnoreCase);
        var familyName = contract.FamilyNameSnapshot!;
        var caregiverName = contract.CaregiverNameSnapshot!;
        var startDate = contract.StartDateSnapshot!.Value.ToString("yyyy-MM-dd");
        var endDate = contract.EndDateSnapshot?.ToString("yyyy-MM-dd") ?? string.Empty;
        var rate = contract.AgreedRateSnapshot?.ToString("0.##") ?? "Theo thỏa thuận";
        var content = templateContent
            .Replace("{{FamilyName}}", familyName, StringComparison.OrdinalIgnoreCase)
            .Replace("{{CaregiverName}}", caregiverName, StringComparison.OrdinalIgnoreCase)
            .Replace("{{StartDate}}", startDate, StringComparison.OrdinalIgnoreCase)
            .Replace("{{EndDate}}", endDate, StringComparison.OrdinalIgnoreCase)
            .Replace("{{ContractDuration}}", booking.ContractDuration?.ToString() ?? string.Empty, StringComparison.OrdinalIgnoreCase)
            .Replace("{{CareRequestTitle}}", request.Title, StringComparison.OrdinalIgnoreCase)
            .Replace("{{Location}}", request.Location ?? string.Empty, StringComparison.OrdinalIgnoreCase)
            .Replace("{{Rate}}", rate, StringComparison.OrdinalIgnoreCase)
            .Replace("{{WorkSchedule}}", scheduleText, StringComparison.OrdinalIgnoreCase);
        if (!ContractTemplateContentValidator.HasAllDataPlaceholders(templateContent))
            content = $"Gia đình: {familyName}\nNgười chăm sóc: {caregiverName}\n" +
                $"Thời gian: {startDate} đến {endDate}\nMức lương: {rate}{GetRateUnit(contract.RateTypeSnapshot)}\n\n{content}";
        if (!hasSchedulePlaceholder)
            content = $"{content}\n\nLịch làm việc:\n{scheduleText}";
        return content;
    }

    private static string GetRateUnit(int? rateType) => rateType switch
    {
        0 => "/giờ",
        1 => "/ngày",
        2 => "/tuần",
        3 => "/tháng",
        _ => string.Empty
    };

    private static string FormatSchedule(IEnumerable<ContractScheduleSlot> scheduleSlots) => string.Join(
        Environment.NewLine,
        scheduleSlots
            .Where(slot => !slot.IsDeleted)
            .OrderBy(slot => slot.DayOfWeek)
            .ThenBy(slot => slot.TimeSlot)
            .GroupBy(slot => slot.DayOfWeek)
            .Select(group => $"{GetDayOfWeekLabel(group.Key)}: {string.Join(", ", group.Select(slot => GetTimeSlotLabel(slot.TimeSlot)))}"));

    private static void ConfirmCareAgreement(BookingRecord booking, Contract contract, Guid caregiverUserId, DateTime now)
    {
        booking.Status = (int)BookingStatus.Confirmed;
        booking.CaregiverConfirmedAt = now;
        booking.CaregiverDeclinedAt = null;
        booking.CaregiverDeclineReason = null;
        booking.UpdatedAt = now;
        booking.UpdatedBy = caregiverUserId;
        contract.SignedByFamily = true;
        contract.FamilySignedAt ??= booking.FamilyConfirmedAt ?? now;
        contract.SignedByCaregiver = true;
        contract.CaregiverSignedAt = now;
        contract.SignedAt = now;
        contract.Status = (int)ContractStatus.FullySigned;
        contract.UpdatedAt = now;
        contract.UpdatedBy = caregiverUserId;
    }

    private async Task NotifyCareAgreementFullySignedAsync(BookingRecord booking, Contract contract, Guid caregiverUserId)
    {
        var familyUserId = booking.FamilyProfile.UserId;
        await notificationService.createNotification(
            familyUserId,
            "Caregiver đã xác nhận booking",
            $"{GetFullName(booking.CaregiverProfile.User)} đã xác nhận booking cho yêu cầu \"{booking.CareApplication.CareRequest.Title}\".",
            NotificationTypes.BookingConfirmed,
            booking.Id,
            "BookingRecord",
            caregiverUserId);
        await notificationService.createNotification(
            familyUserId,
            "Care Agreement đã hoàn tất",
            "Family và Caregiver đã xác nhận điều khoản hợp đồng. Bạn có thể tải PDF Care Agreement.",
            NotificationTypes.CareAgreementFullySigned,
            contract.Id,
            "Contract",
            caregiverUserId);
        await notificationService.createNotification(
            booking.CaregiverProfile.UserId,
            "Care Agreement đã hoàn tất",
            "Bạn và Family đã xác nhận điều khoản hợp đồng. Bạn có thể tải PDF Care Agreement.",
            NotificationTypes.CareAgreementFullySigned,
            contract.Id,
            "Contract",
            caregiverUserId);
        await SendSystemMessageAsync(
            caregiverUserId,
            familyUserId,
            "Caregiver đã ký Care Agreement. Hợp đồng đã hoàn tất, hai bên có thể bắt đầu trao đổi.");
    }

    private async Task<Guid> PersistContractOfferMessageAsync(Guid senderUserId, Guid recipientUserId, Contract contract)
    {
        var conversation = await communicationService.GetOrCreateConversationAsync(senderUserId, recipientUserId);
        var message = await communicationService.SendMessageAsync(new SendMessageDto
        {
            ConversationId = conversation.Id,
            Content = "Đề nghị ký hợp đồng chăm sóc",
            MessageType = 4,
            AttachmentUrl = contract.Id.ToString()
        }, senderUserId);
        return message.Id;
    }

    private async Task SendSystemMessageAsync(Guid senderUserId, Guid recipientUserId, string content)
    {
        var conversation = await communicationService.GetOrCreateConversationAsync(senderUserId, recipientUserId);
        var message = await communicationService.SendMessageAsync(new SendMessageDto
        {
            ConversationId = conversation.Id,
            Content = content,
            MessageType = 3
        }, senderUserId);
        await communicationService.BroadcastPersistedMessageAsync(message.Id);
    }

    private BookingResponse MapBooking(BookingRecord booking, Guid currentUserId)
    {
        var contract = GetCurrentContract(booking);
        var isFamily = booking.FamilyProfile.UserId == currentUserId;
        var isCaregiver = booking.CaregiverProfile.UserId == currentUserId;
        var (lifecycle, lifecycleLabel) = GetLifecycle(booking, contract);
        return new BookingResponse
        {
            Id = booking.Id,
            CareApplicationId = booking.CareApplicationId,
            CareRequestId = booking.CareApplication.CareRequestId,
            CareRequestTitle = booking.CareApplication.CareRequest.Title,
            StartDate = booking.StartDate,
            EndDate = booking.EndDate,
            ContractDuration = booking.ContractDuration ?? (booking.EndDate.HasValue
                ? CalculateDuration(booking.StartDate, booking.EndDate.Value)
                : null),
            AgreedRate = booking.AgreedRate,
            RateType = booking.CareApplication.CareRequest.RateType,
            Status = booking.Status,
            StatusLabel = GetBookingStatusLabel((BookingStatus)booking.Status),
            Lifecycle = lifecycle,
            LifecycleLabel = lifecycleLabel,
            FamilyConfirmedAt = booking.FamilyConfirmedAt,
            CaregiverConfirmedAt = booking.CaregiverConfirmedAt,
            CaregiverDeclinedAt = booking.CaregiverDeclinedAt,
            CaregiverDeclineReason = isFamily ? booking.CaregiverDeclineReason : null,
            CreatedAt = booking.CreatedAt,
            Family = MapParty(booking.FamilyProfile),
            Caregiver = MapParty(booking.CaregiverProfile),
            CanFamilyEdit = isFamily && (BookingStatus)booking.Status == BookingStatus.PendingCaregiverConfirmation && !booking.CaregiverConfirmedAt.HasValue &&
                !(contract?.SignedByCaregiver ?? false),
            CanCaregiverRespond = isCaregiver && (BookingStatus)booking.Status == BookingStatus.PendingCaregiverConfirmation,
            CareAgreement = contract == null ? null : MapContract(contract, booking, currentUserId)
        };
    }

    private CareAgreementResponse MapContract(Contract contract, BookingRecord booking, Guid currentUserId)
    {
        return new CareAgreementResponse
        {
            Id = contract.Id,
            ContractTemplateId = contract.ContractTemplateId,
            ContractTemplateName = contract.ContractTemplate?.Name,
            ContractTemplateVersion = contract.ContractTemplate?.Version,
            ContractContent = contract.ContractContent,
            Status = contract.Status,
            StatusLabel = GetContractStatusLabel((ContractStatus)contract.Status),
            SignedByFamily = contract.SignedByFamily,
            FamilySignedAt = contract.FamilySignedAt,
            SignedByCaregiver = contract.SignedByCaregiver,
            CaregiverSignedAt = contract.CaregiverSignedAt,
            SignedAt = contract.SignedAt,
            CanCurrentUserSign = booking.CaregiverProfile.UserId == currentUserId &&
                (BookingStatus)booking.Status == BookingStatus.PendingCaregiverConfirmation &&
                (ContractStatus)contract.Status == ContractStatus.PendingSignatures &&
                contract.SignedByFamily && !contract.SignedByCaregiver,
            CanDownloadPdf = (ContractStatus)contract.Status == ContractStatus.FullySigned &&
                contract.SignedByFamily && contract.SignedByCaregiver,
            ScheduleSlots = MapScheduleSlots(contract.ContractScheduleSlots)
        };
    }

    private FamilyCareAgreementListItemResponse MapFamilyCareAgreementListItem(Contract contract, Guid familyUserId)
    {
        var booking = contract.BookingRecord;
        var reviewId = booking.Reviews.FirstOrDefault(review => !review.IsDeleted && review.ReviewerUserId == familyUserId)?.Id;
        var (lifecycle, lifecycleLabel) = GetLifecycle(booking, contract);
        var agreement = MapContract(contract, booking, familyUserId);
        return new FamilyCareAgreementListItemResponse
        {
            Id = contract.Id,
            BookingId = booking.Id,
            CareRequestId = booking.CareApplication.CareRequestId,
            CareRequestTitle = booking.CareApplication.CareRequest.Title,
            Caregiver = MapParty(booking.CaregiverProfile),
            StartDate = booking.StartDate,
            EndDate = booking.EndDate,
            AgreedRate = booking.AgreedRate,
            RateType = booking.CareApplication.CareRequest.RateType,
            BookingStatus = booking.Status,
            BookingStatusLabel = GetBookingStatusLabel((BookingStatus)booking.Status),
            Lifecycle = lifecycle,
            LifecycleLabel = lifecycleLabel,
            Status = agreement.Status,
            StatusLabel = agreement.StatusLabel,
            SignedByFamily = agreement.SignedByFamily,
            FamilySignedAt = agreement.FamilySignedAt,
            SignedByCaregiver = agreement.SignedByCaregiver,
            CaregiverSignedAt = agreement.CaregiverSignedAt,
            SignedAt = agreement.SignedAt,
            CanCurrentUserSign = agreement.CanCurrentUserSign,
            CanReviewCaregiver = reviewId == null && CanReviewCaregiver(booking, contract),
            ReviewId = reviewId,
            CreatedAt = contract.CreatedAt
        };
    }

    private CaregiverCareAgreementListItemResponse MapCaregiverCareAgreementListItem(Contract contract, Guid caregiverUserId)
    {
        var booking = contract.BookingRecord;
        var (lifecycle, lifecycleLabel) = GetLifecycle(booking, contract);
        var agreement = MapContract(contract, booking, caregiverUserId);
        return new CaregiverCareAgreementListItemResponse
        {
            Id = contract.Id,
            BookingId = booking.Id,
            CareRequestId = booking.CareApplication.CareRequestId,
            CareRequestTitle = booking.CareApplication.CareRequest.Title,
            Family = MapParty(booking.FamilyProfile),
            StartDate = booking.StartDate,
            EndDate = booking.EndDate,
            AgreedRate = booking.AgreedRate,
            RateType = booking.CareApplication.CareRequest.RateType,
            BookingStatus = booking.Status,
            BookingStatusLabel = GetBookingStatusLabel((BookingStatus)booking.Status),
            Lifecycle = lifecycle,
            LifecycleLabel = lifecycleLabel,
            Status = agreement.Status,
            StatusLabel = agreement.StatusLabel,
            SignedByFamily = agreement.SignedByFamily,
            FamilySignedAt = agreement.FamilySignedAt,
            SignedByCaregiver = agreement.SignedByCaregiver,
            CaregiverSignedAt = agreement.CaregiverSignedAt,
            SignedAt = agreement.SignedAt,
            CanCurrentUserSign = agreement.CanCurrentUserSign,
            CreatedAt = contract.CreatedAt
        };
    }

    private FamilyCareAgreementDetailResponse MapFamilyCareAgreementDetail(Contract contract, Guid familyUserId)
    {
        var booking = contract.BookingRecord;
        var reviewId = booking.Reviews.FirstOrDefault(review => !review.IsDeleted && review.ReviewerUserId == familyUserId)?.Id;
        var (lifecycle, lifecycleLabel) = GetLifecycle(booking, contract);
        var agreement = MapContract(contract, booking, familyUserId);
        return new FamilyCareAgreementDetailResponse
        {
            Id = contract.Id,
            BookingId = booking.Id,
            CareRequestId = booking.CareApplication.CareRequestId,
            CareRequestTitle = booking.CareApplication.CareRequest.Title,
            Family = MapParty(booking.FamilyProfile),
            Caregiver = MapParty(booking.CaregiverProfile),
            StartDate = booking.StartDate,
            EndDate = booking.EndDate,
            ContractDuration = booking.ContractDuration,
            AgreedRate = booking.AgreedRate,
            RateType = booking.CareApplication.CareRequest.RateType,
            BookingStatus = booking.Status,
            BookingStatusLabel = GetBookingStatusLabel((BookingStatus)booking.Status),
            Lifecycle = lifecycle,
            LifecycleLabel = lifecycleLabel,
            CaregiverDeclineReason = booking.CaregiverDeclineReason,
            ContractTemplateId = agreement.ContractTemplateId,
            ContractTemplateName = agreement.ContractTemplateName,
            ContractTemplateVersion = agreement.ContractTemplateVersion,
            ContractContent = agreement.ContractContent,
            Status = agreement.Status,
            StatusLabel = agreement.StatusLabel,
            SignedByFamily = agreement.SignedByFamily,
            FamilySignedAt = agreement.FamilySignedAt,
            SignedByCaregiver = agreement.SignedByCaregiver,
            CaregiverSignedAt = agreement.CaregiverSignedAt,
            SignedAt = agreement.SignedAt,
            CanCurrentUserSign = agreement.CanCurrentUserSign,
            CanReviewCaregiver = reviewId == null && CanReviewCaregiver(booking, contract),
            ReviewId = reviewId,
            CanDownloadPdf = agreement.CanDownloadPdf,
            ScheduleSlots = agreement.ScheduleSlots,
            CreatedAt = contract.CreatedAt
        };
    }

    private CaregiverCareAgreementDetailResponse MapCaregiverCareAgreementDetail(Contract contract, Guid caregiverUserId)
    {
        var booking = contract.BookingRecord;
        var (lifecycle, lifecycleLabel) = GetLifecycle(booking, contract);
        var agreement = MapContract(contract, booking, caregiverUserId);
        return new CaregiverCareAgreementDetailResponse
        {
            Id = contract.Id,
            BookingId = booking.Id,
            CareRequestId = booking.CareApplication.CareRequestId,
            CareRequestTitle = booking.CareApplication.CareRequest.Title,
            Family = MapParty(booking.FamilyProfile),
            Caregiver = MapParty(booking.CaregiverProfile),
            StartDate = booking.StartDate,
            EndDate = booking.EndDate,
            ContractDuration = booking.ContractDuration,
            AgreedRate = booking.AgreedRate,
            RateType = booking.CareApplication.CareRequest.RateType,
            BookingStatus = booking.Status,
            BookingStatusLabel = GetBookingStatusLabel((BookingStatus)booking.Status),
            Lifecycle = lifecycle,
            LifecycleLabel = lifecycleLabel,
            CaregiverDeclineReason = booking.CaregiverDeclineReason,
            ContractTemplateId = agreement.ContractTemplateId,
            ContractTemplateName = agreement.ContractTemplateName,
            ContractTemplateVersion = agreement.ContractTemplateVersion,
            ContractContent = agreement.ContractContent,
            Status = agreement.Status,
            StatusLabel = agreement.StatusLabel,
            SignedByFamily = agreement.SignedByFamily,
            FamilySignedAt = agreement.FamilySignedAt,
            SignedByCaregiver = agreement.SignedByCaregiver,
            CaregiverSignedAt = agreement.CaregiverSignedAt,
            SignedAt = agreement.SignedAt,
            CanCurrentUserSign = agreement.CanCurrentUserSign,
            CanDownloadPdf = agreement.CanDownloadPdf,
            ScheduleSlots = agreement.ScheduleSlots,
            CreatedAt = contract.CreatedAt
        };
    }

    private static bool CanReviewCaregiver(BookingRecord booking, Contract contract) =>
        booking.StartDate <= CareNestCareDate.Today() &&
        booking.FamilyConfirmedAt.HasValue && booking.CaregiverConfirmedAt.HasValue &&
        contract.SignedByFamily && contract.SignedByCaregiver && !contract.IsDeleted;

    private static IReadOnlyList<ContractScheduleSlotResponse> MapScheduleSlots(IEnumerable<ContractScheduleSlot> slots) => slots
        .Where(slot => !slot.IsDeleted)
        .OrderBy(slot => slot.DayOfWeek)
        .ThenBy(slot => slot.TimeSlot)
        .Select(slot => new ContractScheduleSlotResponse
        {
            Id = slot.Id,
            DayOfWeek = slot.DayOfWeek,
            DayOfWeekLabel = GetDayOfWeekLabel(slot.DayOfWeek),
            TimeSlot = slot.TimeSlot,
            TimeSlotLabel = GetTimeSlotLabel(slot.TimeSlot)
        })
        .ToList();

    private BookingPartyResponse MapParty(FamilyProfile profile) => new()
    {
        ProfileId = profile.Id, UserId = profile.UserId, FullName = GetFullName(profile.User), AvatarUrl = avatarUrlResolver.Resolve(profile.User.AvatarUrl)
    };

    private BookingPartyResponse MapParty(CaregiverProfile profile) => new()
    {
        ProfileId = profile.Id, UserId = profile.UserId, FullName = GetFullName(profile.User), AvatarUrl = avatarUrlResolver.Resolve(profile.User.AvatarUrl)
    };

    private static (string Lifecycle, string Label) GetLifecycle(BookingRecord booking, Contract? contract)
    {
        if ((BookingStatus)booking.Status == BookingStatus.Declined) return ("declined", "Đã bị từ chối");
        if ((BookingStatus)booking.Status == BookingStatus.PendingCaregiverConfirmation) return ("pending_confirmation", "Chờ Caregiver xác nhận");
        if (contract is null || (ContractStatus)contract.Status != ContractStatus.FullySigned) return ("pending_signature", "Chờ ký Care Agreement");
        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        if (booking.StartDate > today) return ("upcoming", "Sắp diễn ra");
        if (booking.EndDate.HasValue && booking.EndDate.Value < today) return ("completed", "Đã hoàn thành");
        return ("active", "Đang chăm sóc");
    }

    private static string GetBookingStatusLabel(BookingStatus status) => status switch
    {
        BookingStatus.PendingCaregiverConfirmation => "Chờ Caregiver xác nhận",
        BookingStatus.Confirmed => "Đã xác nhận",
        BookingStatus.Declined => "Đã từ chối",
        _ => "Không xác định"
    };

    private static string GetDayOfWeekLabel(int dayOfWeek) => dayOfWeek switch
    {
        0 => "Chủ nhật",
        1 => "Thứ hai",
        2 => "Thứ ba",
        3 => "Thứ tư",
        4 => "Thứ năm",
        5 => "Thứ sáu",
        6 => "Thứ bảy",
        _ => "Không xác định"
    };

    private static string GetTimeSlotLabel(int timeSlot) => timeSlot switch
    {
        0 => "Sáng",
        1 => "Chiều",
        2 => "Tối",
        3 => "Đêm",
        _ => "Không xác định"
    };

    private static string GetContractStatusLabel(ContractStatus status) => status switch
    {
        ContractStatus.PendingSignatures => "Chờ ký",
        ContractStatus.FullySigned => "Đã ký đầy đủ",
        ContractStatus.Cancelled => "Đã hủy",
        _ => "Không xác định"
    };

    private static string GetFullName(User user) => $"{user.FirstName} {user.LastName}".Trim();
}
