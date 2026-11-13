using CareNest_API.DTOs.CareTask;
using CareNest_API.DTOs.Communication;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CareTaskService : ICareTaskService
{
    private const int MaxTasksPerTemplate = 366;
    private const int MaxImageEvidence = 5;
    private const int MaxVideoEvidence = 1;
    private readonly ICareTaskRepository _repository;
    private readonly ICareTaskEvidenceStorageService _evidenceStorage;
    private readonly INotificationService _notificationService;
    private readonly ICommunicationService _communicationService;
    private readonly IPushNotificationService _pushNotificationService;

    public CareTaskService(
        ICareTaskRepository repository,
        ICareTaskEvidenceStorageService evidenceStorage,
        INotificationService notificationService,
        ICommunicationService communicationService,
        IPushNotificationService pushNotificationService)
    {
        _repository = repository;
        _evidenceStorage = evidenceStorage;
        _notificationService = notificationService;
        _communicationService = communicationService;
        _pushNotificationService = pushNotificationService;
    }

    public async Task<List<CareTaskContractResponse>> GetFamilyContractsAsync(Guid familyUserId)
    {
        var contracts = await _repository.GetFamilyContractsAsync(familyUserId);
        return contracts.Select(contract => new CareTaskContractResponse
        {
            ContractId = contract.Id,
            CaregiverUserId = contract.BookingRecord.CaregiverProfile.UserId,
            StartDate = contract.BookingRecord.StartDate,
            EndDate = contract.BookingRecord.EndDate,
            ScheduleSlots = contract.ContractScheduleSlots
                .Where(slot => !slot.IsDeleted)
                .Select(slot => new CareTaskContractScheduleSlotResponse
                {
                    DayOfWeek = slot.DayOfWeek,
                    TimeSlot = slot.TimeSlot
                }).ToList()
        }).ToList();
    }

    public async Task<CareTaskTemplateResponse> GetTemplateAsync(Guid familyUserId, Guid templateId)
    {
        var template = await _repository.GetTemplateForFamilyAsync(templateId, familyUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy nhiệm vụ chăm sóc.");
        return MapTemplate(template, template.CareTaskOccurrences.Count(occurrence => !occurrence.IsDeleted));
    }

    public async Task<CareTaskTemplateResponse> CreateTemplateAsync(Guid familyUserId, CreateCareTaskTemplateRequest request)
    {
        var contract = await RequireFamilyContractAsync(familyUserId, request.ContractId);
        await RequireElderForContractFamilyAsync(familyUserId, request.ElderProfileId);
        var normalized = NormalizeAndValidate(request, contract);
        var now = DateTime.UtcNow;
        var template = new CareTaskTemplate
        {
            Id = Guid.NewGuid(),
            ContractId = contract.Id,
            ElderProfileId = request.ElderProfileId,
            Title = normalized.Title,
            Description = normalized.Description,
            RepeatPattern = (byte)request.RepeatPattern,
            StartDate = request.StartDate,
            EndDate = request.EndDate,
            ScheduledStartTime = request.ScheduledStartTime,
            ScheduledEndTime = request.ScheduledEndTime,
            DaysOfWeekMask = normalized.DaysOfWeekMask,
            TimeZoneId = normalized.TimeZone.Id,
            ReminderOffsetMinutes = request.ReminderOffsetMinutes,
            IsActive = true,
            CreatedAt = now,
            CreatedBy = familyUserId,
            IsDeleted = false
        };
        var occurrences = BuildOccurrences(template, contract, now, familyUserId);
        if (occurrences.Count == 0)
            throw new InvalidOperationException("Vui lòng chọn thời gian thực hiện trong tương lai.");
        _repository.AddTemplate(template);
        _repository.AddOccurrences(occurrences);
        foreach (var occurrence in occurrences)
            _repository.AddHistory(CreateHistory(occurrence.Id, null, CareTaskOccurrenceStatus.Pending, "Created", null, familyUserId, now));
        await _repository.SaveChangesAsync();
        return MapTemplate(template, occurrences.Count);
    }

    public async Task<CareTaskTemplateResponse> UpdateTemplateAsync(Guid familyUserId, Guid templateId, UpdateCareTaskTemplateRequest request)
    {
        var template = await _repository.GetTemplateForFamilyAsync(templateId, familyUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy nhiệm vụ chăm sóc.");
        var contract = await RequireFamilyContractAsync(familyUserId, template.ContractId);
        var normalized = NormalizeAndValidate(request, contract);
        var now = DateTime.UtcNow;

        foreach (var occurrence in template.CareTaskOccurrences.Where(occurrence =>
                     occurrence.ScheduledStartAtUtc > now &&
                     occurrence.Status == (byte)CareTaskOccurrenceStatus.Pending))
        {
            occurrence.IsDeleted = true;
            occurrence.UpdatedAt = now;
            occurrence.UpdatedBy = familyUserId;
        }

        template.Title = normalized.Title;
        template.Description = normalized.Description;
        template.RepeatPattern = (byte)request.RepeatPattern;
        template.StartDate = request.StartDate;
        template.EndDate = request.EndDate;
        template.ScheduledStartTime = request.ScheduledStartTime;
        template.ScheduledEndTime = request.ScheduledEndTime;
        template.DaysOfWeekMask = normalized.DaysOfWeekMask;
        template.TimeZoneId = normalized.TimeZone.Id;
        template.ReminderOffsetMinutes = request.ReminderOffsetMinutes;
        template.IsActive = request.IsActive;
        template.UpdatedAt = now;
        template.UpdatedBy = familyUserId;

        var newOccurrences = request.IsActive
            ? BuildOccurrences(template, contract, now, familyUserId)
                .Where(candidate => !template.CareTaskOccurrences.Any(existing =>
                    !existing.IsDeleted && existing.ScheduledStartAtUtc == candidate.ScheduledStartAtUtc))
                .ToList()
            : [];
        if (request.IsActive && newOccurrences.Count == 0)
            throw new InvalidOperationException("Vui lòng chọn thời gian thực hiện trong tương lai.");
        _repository.AddOccurrences(newOccurrences);
        foreach (var occurrence in newOccurrences)
            _repository.AddHistory(CreateHistory(occurrence.Id, null, CareTaskOccurrenceStatus.Pending, "Created", null, familyUserId, now));
        await _repository.SaveChangesAsync();
        return MapTemplate(template, template.CareTaskOccurrences.Count(occurrence => !occurrence.IsDeleted));
    }

    public async Task DeleteTemplateAsync(Guid familyUserId, Guid templateId)
    {
        var template = await _repository.GetTemplateForFamilyAsync(templateId, familyUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy nhiệm vụ chăm sóc.");
        var now = DateTime.UtcNow;
        template.IsActive = false;
        template.IsDeleted = true;
        template.UpdatedAt = now;
        template.UpdatedBy = familyUserId;
        foreach (var occurrence in template.CareTaskOccurrences.Where(occurrence =>
                     occurrence.ScheduledStartAtUtc > now &&
                     occurrence.Status == (byte)CareTaskOccurrenceStatus.Pending))
        {
            occurrence.IsDeleted = true;
            occurrence.UpdatedAt = now;
            occurrence.UpdatedBy = familyUserId;
        }
        await _repository.SaveChangesAsync();
    }

    public async Task<List<CareTaskOccurrenceResponse>> GetFamilyOccurrencesAsync(Guid familyUserId, Guid contractId, DateOnly date)
    {
        await RequireFamilyContractAsync(familyUserId, contractId);
        var (fromUtc, toUtc) = GetUtcDayRange(date, "SE Asia Standard Time");
        var occurrences = await _repository.GetFamilyOccurrencesAsync(familyUserId, contractId, fromUtc, toUtc);
        return occurrences.Select(MapOccurrence).ToList();
    }

    public async Task<List<CareTaskOccurrenceResponse>> GetCaregiverOccurrencesAsync(Guid caregiverUserId, DateOnly fromDate, DateOnly toDate)
    {
        if (toDate < fromDate || toDate.DayNumber - fromDate.DayNumber > 31)
            throw new InvalidOperationException("Khoảng thời gian xem nhiệm vụ phải từ 1 đến 32 ngày.");
        var (fromUtc, _) = GetUtcDayRange(fromDate, "SE Asia Standard Time");
        var (_, toUtc) = GetUtcDayRange(toDate, "SE Asia Standard Time");
        var occurrences = await _repository.GetCaregiverOccurrencesAsync(caregiverUserId, fromUtc, toUtc);
        return occurrences.Select(MapOccurrence).ToList();
    }

    public async Task<CareTaskOccurrenceResponse> GetOccurrenceAsync(Guid userId, Guid occurrenceId)
    {
        var occurrence = await _repository.GetOccurrenceForParticipantAsync(occurrenceId, userId)
            ?? throw new KeyNotFoundException("Không tìm thấy nhiệm vụ hoặc bạn không có quyền xem.");
        return MapOccurrence(occurrence);
    }

    public async Task<CareTaskOccurrenceResponse> CompleteOccurrenceAsync(Guid caregiverUserId, Guid occurrenceId, CompleteCareTaskOccurrenceRequest request)
    {
        var occurrence = await RequireCaregiverOccurrenceAsync(caregiverUserId, occurrenceId);
        var status = (CareTaskOccurrenceStatus)occurrence.Status;
        if (status is not CareTaskOccurrenceStatus.Pending and not CareTaskOccurrenceStatus.Overdue)
            throw new InvalidOperationException("Chỉ có thể hoàn thành nhiệm vụ đang chờ hoặc quá hạn.");

        var now = DateTime.UtcNow;
        occurrence.Status = (byte)CareTaskOccurrenceStatus.Completed;
        occurrence.CompletedAt = now;
        occurrence.CompletedByUserId = caregiverUserId;
        occurrence.CompletionNote = request.CompletionNote?.Trim();
        occurrence.UpdatedAt = now;
        occurrence.UpdatedBy = caregiverUserId;
        _repository.AddHistory(CreateHistory(occurrence.Id, status, CareTaskOccurrenceStatus.Completed, "Completed", occurrence.CompletionNote, caregiverUserId, now));
        await _repository.SaveChangesAsync();

        var familyUserId = occurrence.CareTaskTemplate.Contract.BookingRecord.FamilyProfile.UserId;
        await _notificationService.createNotification(
            familyUserId,
            "Nhiệm vụ chăm sóc đã hoàn thành",
            $"Caregiver đã hoàn thành nhiệm vụ \"{occurrence.CareTaskTemplate.Title}\".",
            NotificationTypes.CareTaskCompleted,
            occurrence.Id,
            "CareTaskOccurrence",
            caregiverUserId);

        var conversation = await _communicationService.GetOrCreateConversationAsync(caregiverUserId, familyUserId);
        var message = await _communicationService.SendMessageAsync(new SendMessageDto
        {
            ConversationId = conversation.Id,
            Content = $"Đã hoàn thành nhiệm vụ chăm sóc: {occurrence.CareTaskTemplate.Title}.",
            MessageType = 3
        }, caregiverUserId);
        await _communicationService.BroadcastPersistedMessageAsync(message.Id);

        return MapOccurrence(occurrence);
    }

    public async Task<CareTaskEvidenceResponse> UploadEvidenceAsync(Guid caregiverUserId, Guid occurrenceId, UploadCareTaskEvidenceRequest request, CancellationToken cancellationToken = default)
    {
        var occurrence = await RequireCaregiverOccurrenceAsync(caregiverUserId, occurrenceId);
        if ((CareTaskOccurrenceStatus)occurrence.Status is not (CareTaskOccurrenceStatus.Pending or CareTaskOccurrenceStatus.Overdue))
            throw new InvalidOperationException("Chỉ có thể tải minh chứng trước khi hoàn thành nhiệm vụ.");

        var stored = await _evidenceStorage.UploadAsync(occurrence.CareTaskTemplate.ContractId, occurrence.Id, request.File, cancellationToken);
        var existing = occurrence.CareTaskEvidences.Where(evidence => !evidence.IsDeleted).ToList();
        if (stored.MediaType == (byte)CareTaskEvidenceMediaType.Image && existing.Count(evidence => evidence.MediaType == stored.MediaType) >= MaxImageEvidence ||
            stored.MediaType == (byte)CareTaskEvidenceMediaType.Video && existing.Count(evidence => evidence.MediaType == stored.MediaType) >= MaxVideoEvidence)
        {
            await _evidenceStorage.DeleteIfManagedAsync(stored.StorageKey, cancellationToken);
            throw new InvalidOperationException(stored.MediaType == (byte)CareTaskEvidenceMediaType.Image
                ? "Mỗi nhiệm vụ chỉ được tải tối đa 5 ảnh minh chứng."
                : "Mỗi nhiệm vụ chỉ được tải tối đa 1 video minh chứng.");
        }

        var evidence = new CareTaskEvidence
        {
            Id = Guid.NewGuid(),
            CareTaskOccurrenceId = occurrence.Id,
            MediaType = stored.MediaType,
            StorageProvider = "AzureBlob",
            StorageKey = stored.StorageKey,
            FileName = stored.FileName,
            MimeType = stored.MimeType,
            FileSizeBytes = stored.FileSizeBytes,
            UploadedAt = DateTime.UtcNow,
            UploadedByUserId = caregiverUserId,
            IsDeleted = false
        };
        _repository.AddEvidence(evidence);
        try
        {
            await _repository.SaveChangesAsync();
        }
        catch
        {
            await _evidenceStorage.DeleteIfManagedAsync(stored.StorageKey, cancellationToken);
            throw;
        }
        return MapEvidence(evidence);
    }

    public async Task DeleteEvidenceAsync(Guid caregiverUserId, Guid occurrenceId, Guid evidenceId, CancellationToken cancellationToken = default)
    {
        var occurrence = await RequireCaregiverOccurrenceAsync(caregiverUserId, occurrenceId);
        if ((CareTaskOccurrenceStatus)occurrence.Status is not (CareTaskOccurrenceStatus.Pending or CareTaskOccurrenceStatus.Overdue))
            throw new InvalidOperationException("Không thể xóa minh chứng của nhiệm vụ đã xử lý.");
        var evidence = occurrence.CareTaskEvidences.FirstOrDefault(item => item.Id == evidenceId && !item.IsDeleted)
            ?? throw new KeyNotFoundException("Không tìm thấy minh chứng.");
        evidence.IsDeleted = true;
        await _repository.SaveChangesAsync();
        await _evidenceStorage.DeleteIfManagedAsync(evidence.StorageKey, cancellationToken);
    }

    public async Task<int> SendDueRemindersAsync(CancellationToken cancellationToken = default)
    {
        var now = DateTime.UtcNow;
        var occurrences = await _repository.GetOccurrencesNeedingReminderAsync(now);
        foreach (var occurrence in occurrences)
        {
            occurrence.ReminderSentAt = now;
            occurrence.UpdatedAt = now;
        }
        if (occurrences.Count == 0) return 0;
        await _repository.SaveChangesAsync();
        foreach (var occurrence in occurrences)
        {
            // Also protects caregivers from reminders for older templates
            // created before contract schedule validation was introduced.
            if (!OccurrenceFitsContract(occurrence)) continue;
            await _notificationService.createNotification(
                occurrence.CareTaskTemplate.Contract.BookingRecord.CaregiverProfile.UserId,
                "Bạn có nhiệm vụ chăm sóc cần thực hiện",
                $"Nhiệm vụ \"{occurrence.CareTaskTemplate.Title}\" sắp đến giờ thực hiện.",
                NotificationTypes.CareTaskReminder,
                occurrence.Id,
                "CareTaskOccurrence",
                null);
            await _pushNotificationService.SendToUserAsync(
                occurrence.CareTaskTemplate.Contract.BookingRecord.CaregiverProfile.UserId,
                new PushNotificationMessage(
                    "Bạn có nhiệm vụ chăm sóc cần thực hiện",
                    $"Nhiệm vụ \"{occurrence.CareTaskTemplate.Title}\" sắp đến giờ thực hiện.",
                    new Dictionary<string, string>
                    {
                        ["route"] = "/notifications",
                        ["type"] = "care_task_reminder",
                        ["occurrenceId"] = occurrence.Id.ToString()
                    }),
                cancellationToken);
        }
        return occurrences.Count;
    }

    public async Task<int> UpdateOccurrenceStatusesAsync(CancellationToken cancellationToken = default)
    {
        var now = DateTime.UtcNow;
        var occurrences = await _repository.GetOccurrencesNeedingStatusUpdateAsync(now);
        var missed = new List<CareTaskOccurrence>();
        foreach (var occurrence in occurrences)
        {
            var previous = (CareTaskOccurrenceStatus)occurrence.Status;
            var next = occurrence.ScheduledEndAtUtc <= now
                ? CareTaskOccurrenceStatus.Missed
                : CareTaskOccurrenceStatus.Overdue;
            if (previous == next) continue;
            occurrence.Status = (byte)next;
            occurrence.UpdatedAt = now;
            _repository.AddHistory(CreateHistory(occurrence.Id, previous, next, next == CareTaskOccurrenceStatus.Missed ? "Missed" : "Overdue", null, null, now));
            if (next == CareTaskOccurrenceStatus.Missed) missed.Add(occurrence);
        }
        if (occurrences.Count == 0) return 0;
        await _repository.SaveChangesAsync();
        foreach (var occurrence in missed)
        {
            await _notificationService.createNotification(
                occurrence.CareTaskTemplate.Contract.BookingRecord.FamilyProfile.UserId,
                "Nhiệm vụ chăm sóc bị bỏ lỡ",
                $"Nhiệm vụ \"{occurrence.CareTaskTemplate.Title}\" đã quá thời gian thực hiện.",
                NotificationTypes.CareTaskMissed,
                occurrence.Id,
                "CareTaskOccurrence",
                null);
        }
        return occurrences.Count;
    }

    private async Task<Contract> RequireFamilyContractAsync(Guid familyUserId, Guid contractId) =>
        await _repository.GetContractForFamilyAsync(contractId, familyUserId)
        ?? throw new InvalidOperationException("Contract chưa được hai bên ký hoặc không thuộc Family hiện tại.");

    private async Task RequireElderForContractFamilyAsync(Guid familyUserId, Guid elderProfileId)
    {
        if (await _repository.GetElderForFamilyAsync(elderProfileId, familyUserId) == null)
            throw new InvalidOperationException("Người cao tuổi không thuộc Family hiện tại.");
    }

    private async Task<CareTaskOccurrence> RequireCaregiverOccurrenceAsync(Guid caregiverUserId, Guid occurrenceId)
    {
        var occurrence = await _repository.GetOccurrenceForParticipantAsync(occurrenceId, caregiverUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy nhiệm vụ.");
        if (occurrence.CareTaskTemplate.Contract.BookingRecord.CaregiverProfile.UserId != caregiverUserId)
            throw new UnauthorizedAccessException("Bạn không có quyền thực hiện nhiệm vụ này.");
        return occurrence;
    }

    private static (string Title, string? Description, byte? DaysOfWeekMask, TimeZoneInfo TimeZone) NormalizeAndValidate(
        CreateCareTaskTemplateRequest request, Contract contract) => NormalizeAndValidateCore(
            request.Title, request.Description, request.RepeatPattern, request.StartDate, request.EndDate,
            request.ScheduledStartTime, request.ScheduledEndTime, request.DaysOfWeekMask, request.TimeZoneId, contract);

    private static (string Title, string? Description, byte? DaysOfWeekMask, TimeZoneInfo TimeZone) NormalizeAndValidate(
        UpdateCareTaskTemplateRequest request, Contract contract) => NormalizeAndValidateCore(
            request.Title, request.Description, request.RepeatPattern, request.StartDate, request.EndDate,
            request.ScheduledStartTime, request.ScheduledEndTime, request.DaysOfWeekMask, request.TimeZoneId, contract);

    private static (string Title, string? Description, byte? DaysOfWeekMask, TimeZoneInfo TimeZone) NormalizeAndValidateCore(
        string title, string? description, CareTaskRepeatPattern repeatPattern, DateOnly startDate, DateOnly endDate,
        TimeOnly startTime, TimeOnly endTime, byte? daysOfWeekMask, string? timeZoneId, Contract contract)
    {
        if (string.IsNullOrWhiteSpace(title)) throw new InvalidOperationException("Tiêu đề nhiệm vụ là bắt buộc.");
        if (!Enum.IsDefined(repeatPattern)) throw new InvalidOperationException("Kiểu lặp nhiệm vụ không hợp lệ.");
        if (endDate < startDate || endDate.DayNumber - startDate.DayNumber >= MaxTasksPerTemplate)
            throw new InvalidOperationException("Khoảng thời gian nhiệm vụ phải từ 1 đến 366 ngày.");
        if (startDate < contract.BookingRecord.StartDate)
            throw new InvalidOperationException("Nhiệm vụ không thể bắt đầu trước ngày bắt đầu booking.");
        if (contract.BookingRecord.EndDate.HasValue && endDate > contract.BookingRecord.EndDate.Value)
            throw new InvalidOperationException("Nhiệm vụ không thể vượt quá ngày kết thúc booking.");
        if (contract.BookingRecord.EndDate.HasValue && contract.BookingRecord.EndDate.Value < DateOnly.FromDateTime(DateTime.UtcNow))
            throw new InvalidOperationException("Contract đã hết hạn, không thể tạo nhiệm vụ mới.");
        if (startTime >= endTime) throw new InvalidOperationException("Giờ kết thúc phải sau giờ bắt đầu.");
        if (repeatPattern == CareTaskRepeatPattern.Once && endDate != startDate)
            throw new InvalidOperationException("Nhiệm vụ một lần phải có ngày bắt đầu và kết thúc giống nhau.");
        if (repeatPattern == CareTaskRepeatPattern.Weekly && (!daysOfWeekMask.HasValue || daysOfWeekMask.Value == 0))
            throw new InvalidOperationException("Nhiệm vụ lặp theo tuần phải chọn ít nhất một ngày.");

        var eligibleDays = contract.ContractScheduleSlots
            .Where(slot => !slot.IsDeleted && FitsTimeSlot(slot.TimeSlot, startTime, endTime))
            .Select(slot => OccurrenceDayForSlot(slot.DayOfWeek, slot.TimeSlot, endTime))
            .ToHashSet();
        if (eligibleDays.Count == 0)
            throw new InvalidOperationException("Giờ nhiệm vụ phải nằm trọn trong một ca làm việc của hợp đồng.");
        if (!eligibleDays.Contains((int)startDate.DayOfWeek))
            throw new InvalidOperationException("Ngày bắt đầu không có ca làm việc phù hợp trong hợp đồng.");
        if (repeatPattern == CareTaskRepeatPattern.Weekly &&
            Enumerable.Range(0, 7).Any(day => (daysOfWeekMask!.Value & (1 << day)) != 0 && !eligibleDays.Contains(day)))
            throw new InvalidOperationException("Ngày lặp đã chọn không có ca làm việc phù hợp trong hợp đồng.");

        try
        {
            var timeZone = TimeZoneInfo.FindSystemTimeZoneById(string.IsNullOrWhiteSpace(timeZoneId) ? "SE Asia Standard Time" : timeZoneId.Trim());
            return (title.Trim(), string.IsNullOrWhiteSpace(description) ? null : description.Trim(),
                repeatPattern == CareTaskRepeatPattern.Weekly ? daysOfWeekMask : null, timeZone);
        }
        catch (TimeZoneNotFoundException)
        {
            throw new InvalidOperationException("Múi giờ nhiệm vụ không hợp lệ.");
        }
    }

    private static List<CareTaskOccurrence> BuildOccurrences(CareTaskTemplate template, Contract contract, DateTime nowUtc, Guid userId)
    {
        var timeZone = TimeZoneInfo.FindSystemTimeZoneById(template.TimeZoneId);
        var occurrences = new List<CareTaskOccurrence>();
        for (var date = template.StartDate; date <= template.EndDate; date = date.AddDays(1))
        {
            if (!ShouldCreateOccurrence(template, date) ||
                !contract.ContractScheduleSlots.Any(slot => !slot.IsDeleted &&
                    OccurrenceDayForSlot(slot.DayOfWeek, slot.TimeSlot, template.ScheduledEndTime!.Value) == (int)date.DayOfWeek &&
                    FitsTimeSlot(slot.TimeSlot, template.ScheduledStartTime, template.ScheduledEndTime!.Value))) continue;
            var startUtc = ToUtc(date, template.ScheduledStartTime, timeZone);
            if (startUtc <= nowUtc) continue;
            occurrences.Add(new CareTaskOccurrence
            {
                Id = Guid.NewGuid(),
                CareTaskTemplateId = template.Id,
                ScheduledStartAtUtc = startUtc,
                ScheduledEndAtUtc = ToUtc(date, template.ScheduledEndTime!.Value, timeZone),
                Status = (byte)CareTaskOccurrenceStatus.Pending,
                CreatedAt = nowUtc,
                CreatedBy = userId,
                IsDeleted = false
            });
        }
        return occurrences;
    }

    private static bool ShouldCreateOccurrence(CareTaskTemplate template, DateOnly date) =>
        (CareTaskRepeatPattern)template.RepeatPattern switch
        {
            CareTaskRepeatPattern.Once => date == template.StartDate,
            CareTaskRepeatPattern.Daily => true,
            CareTaskRepeatPattern.Weekly => (template.DaysOfWeekMask!.Value & (1 << (int)date.DayOfWeek)) != 0,
            _ => false
        };

    private static bool FitsTimeSlot(int slot, TimeOnly start, TimeOnly end) => slot switch
    {
        0 => start >= new TimeOnly(6, 0) && end <= new TimeOnly(12, 0),
        1 => start >= new TimeOnly(12, 0) && end <= new TimeOnly(18, 0),
        2 => start >= new TimeOnly(18, 0) && end <= new TimeOnly(22, 0),
        3 => (start >= new TimeOnly(22, 0) && end > start) ||
             (start >= TimeOnly.MinValue && end <= new TimeOnly(6, 0)),
        _ => false
    };

    private static int OccurrenceDayForSlot(int contractDay, int slot, TimeOnly end) =>
        slot == 3 && end <= new TimeOnly(6, 0)
            ? (contractDay + 1) % 7
            : contractDay;

    private static bool OccurrenceFitsContract(CareTaskOccurrence occurrence)
    {
        var template = occurrence.CareTaskTemplate;
        var booking = template.Contract.BookingRecord;
        var zone = TimeZoneInfo.FindSystemTimeZoneById(template.TimeZoneId);
        var local = TimeZoneInfo.ConvertTimeFromUtc(occurrence.ScheduledStartAtUtc, zone);
        var date = DateOnly.FromDateTime(local);
        return date >= booking.StartDate &&
            (!booking.EndDate.HasValue || date <= booking.EndDate.Value) &&
            template.Contract.ContractScheduleSlots.Any(slot => !slot.IsDeleted &&
                OccurrenceDayForSlot(slot.DayOfWeek, slot.TimeSlot, template.ScheduledEndTime!.Value) == (int)date.DayOfWeek &&
                FitsTimeSlot(slot.TimeSlot, template.ScheduledStartTime, template.ScheduledEndTime!.Value));
    }

    private static DateTime ToUtc(DateOnly date, TimeOnly time, TimeZoneInfo timeZone) =>
        TimeZoneInfo.ConvertTimeToUtc(DateTime.SpecifyKind(date.ToDateTime(time), DateTimeKind.Unspecified), timeZone);

    private static (DateTime FromUtc, DateTime ToUtc) GetUtcDayRange(DateOnly date, string timeZoneId)
    {
        var timeZone = TimeZoneInfo.FindSystemTimeZoneById(timeZoneId);
        return (ToUtc(date, TimeOnly.MinValue, timeZone), ToUtc(date.AddDays(1), TimeOnly.MinValue, timeZone));
    }

    private CareTaskOccurrenceResponse MapOccurrence(CareTaskOccurrence occurrence) => new()
    {
        Id = occurrence.Id,
        TemplateId = occurrence.CareTaskTemplateId,
        ContractId = occurrence.CareTaskTemplate.ContractId,
        ElderProfileId = occurrence.CareTaskTemplate.ElderProfileId,
        Title = occurrence.CareTaskTemplate.Title,
        Description = occurrence.CareTaskTemplate.Description,
        ScheduledStartAtUtc = DateTime.SpecifyKind(occurrence.ScheduledStartAtUtc, DateTimeKind.Utc),
        ScheduledEndAtUtc = occurrence.ScheduledEndAtUtc is { } scheduledEnd
            ? DateTime.SpecifyKind(scheduledEnd, DateTimeKind.Utc)
            : null,
        Status = (CareTaskOccurrenceStatus)occurrence.Status,
        CompletedAt = occurrence.CompletedAt is { } completedAt
            ? DateTime.SpecifyKind(completedAt, DateTimeKind.Utc)
            : null,
        CompletionNote = occurrence.CompletionNote,
        Evidences = occurrence.CareTaskEvidences.Where(evidence => !evidence.IsDeleted).OrderBy(evidence => evidence.UploadedAt)
            .Select(MapEvidence).ToList()
    };

    private CareTaskEvidenceResponse MapEvidence(CareTaskEvidence evidence) => new()
    {
        Id = evidence.Id,
        MediaType = (CareTaskEvidenceMediaType)evidence.MediaType,
        FileName = evidence.FileName,
        MimeType = evidence.MimeType,
        FileSizeBytes = evidence.FileSizeBytes,
        Url = _evidenceStorage.CreateReadUrl(evidence.StorageKey) ?? string.Empty,
        UploadedAt = evidence.UploadedAt
    };

    private static CareTaskTemplateResponse MapTemplate(CareTaskTemplate template, int occurrenceCount) => new()
    {
        Id = template.Id,
        ContractId = template.ContractId,
        ElderProfileId = template.ElderProfileId,
        Title = template.Title,
        Description = template.Description,
        RepeatPattern = (CareTaskRepeatPattern)template.RepeatPattern,
        StartDate = template.StartDate,
        EndDate = template.EndDate!.Value,
        ScheduledStartTime = template.ScheduledStartTime,
        ScheduledEndTime = template.ScheduledEndTime!.Value,
        DaysOfWeekMask = template.DaysOfWeekMask,
        TimeZoneId = template.TimeZoneId,
        ReminderOffsetMinutes = template.ReminderOffsetMinutes,
        IsActive = template.IsActive,
        OccurrenceCount = occurrenceCount
    };

    private static CareTaskStatusHistory CreateHistory(
        Guid occurrenceId,
        CareTaskOccurrenceStatus? previousStatus,
        CareTaskOccurrenceStatus newStatus,
        string actionType,
        string? note,
        Guid? performedByUserId,
        DateTime createdAt) => new()
    {
        Id = Guid.NewGuid(),
        CareTaskOccurrenceId = occurrenceId,
        PreviousStatus = previousStatus.HasValue ? (byte)previousStatus.Value : null,
        NewStatus = (byte)newStatus,
        ActionType = actionType,
        Note = note,
        PerformedByUserId = performedByUserId,
        CreatedAt = createdAt
    };
}
