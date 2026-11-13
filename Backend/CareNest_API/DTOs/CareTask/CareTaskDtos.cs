using System.ComponentModel.DataAnnotations;
using CareNest_API.Enums;
using Microsoft.AspNetCore.Http;

namespace CareNest_API.DTOs.CareTask;

public sealed class CreateCareTaskTemplateRequest
{
    [Required] public Guid ContractId { get; set; }
    [Required] public Guid ElderProfileId { get; set; }
    [Required, StringLength(400)] public string Title { get; set; } = null!;
    [StringLength(2000)] public string? Description { get; set; }
    [Required] public CareTaskRepeatPattern RepeatPattern { get; set; }
    [Required] public DateOnly StartDate { get; set; }
    [Required] public DateOnly EndDate { get; set; }
    [Required] public TimeOnly ScheduledStartTime { get; set; }
    [Required] public TimeOnly ScheduledEndTime { get; set; }
    public byte? DaysOfWeekMask { get; set; }
    [StringLength(100)] public string? TimeZoneId { get; set; }
    [Range(0, 1440)] public int ReminderOffsetMinutes { get; set; }
}

public sealed class UpdateCareTaskTemplateRequest
{
    [Required, StringLength(400)] public string Title { get; set; } = null!;
    [StringLength(2000)] public string? Description { get; set; }
    [Required] public CareTaskRepeatPattern RepeatPattern { get; set; }
    [Required] public DateOnly StartDate { get; set; }
    [Required] public DateOnly EndDate { get; set; }
    [Required] public TimeOnly ScheduledStartTime { get; set; }
    [Required] public TimeOnly ScheduledEndTime { get; set; }
    public byte? DaysOfWeekMask { get; set; }
    [StringLength(100)] public string? TimeZoneId { get; set; }
    [Range(0, 1440)] public int ReminderOffsetMinutes { get; set; }
    public bool IsActive { get; set; } = true;
}

public sealed class CompleteCareTaskOccurrenceRequest
{
    [StringLength(2000)] public string? CompletionNote { get; set; }
}

public sealed class UploadCareTaskEvidenceRequest
{
    [Required] public IFormFile File { get; set; } = null!;
}

public sealed class CareTaskEvidenceResponse
{
    public Guid Id { get; init; }
    public CareTaskEvidenceMediaType MediaType { get; init; }
    public string FileName { get; init; } = null!;
    public string MimeType { get; init; } = null!;
    public long FileSizeBytes { get; init; }
    public string Url { get; init; } = null!;
    public DateTime UploadedAt { get; init; }
}

public sealed class CareTaskOccurrenceResponse
{
    public Guid Id { get; init; }
    public Guid TemplateId { get; init; }
    public Guid ContractId { get; init; }
    public Guid ElderProfileId { get; init; }
    public string Title { get; init; } = null!;
    public string? Description { get; init; }
    public DateTime ScheduledStartAtUtc { get; init; }
    public DateTime? ScheduledEndAtUtc { get; init; }
    public CareTaskOccurrenceStatus Status { get; init; }
    public DateTime? CompletedAt { get; init; }
    public string? CompletionNote { get; init; }
    public IReadOnlyList<CareTaskEvidenceResponse> Evidences { get; init; } = [];
}

public sealed class CareTaskTemplateResponse
{
    public Guid Id { get; init; }
    public Guid ContractId { get; init; }
    public Guid ElderProfileId { get; init; }
    public string Title { get; init; } = null!;
    public string? Description { get; init; }
    public CareTaskRepeatPattern RepeatPattern { get; init; }
    public DateOnly StartDate { get; init; }
    public DateOnly EndDate { get; init; }
    public TimeOnly ScheduledStartTime { get; init; }
    public TimeOnly ScheduledEndTime { get; init; }
    public byte? DaysOfWeekMask { get; init; }
    public string TimeZoneId { get; init; } = null!;
    public int ReminderOffsetMinutes { get; init; }
    public bool IsActive { get; init; }
    public int OccurrenceCount { get; init; }
}

public sealed class CareTaskContractResponse
{
    public Guid ContractId { get; init; }
    public Guid CaregiverUserId { get; init; }
    public DateOnly StartDate { get; init; }
    public DateOnly? EndDate { get; init; }
    public IReadOnlyList<CareTaskContractScheduleSlotResponse> ScheduleSlots { get; init; } = [];
}

public sealed class CareTaskContractScheduleSlotResponse
{
    public int DayOfWeek { get; init; }
    public int TimeSlot { get; init; }
}
