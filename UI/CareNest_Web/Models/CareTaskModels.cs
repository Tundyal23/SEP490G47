using System.ComponentModel.DataAnnotations;

namespace CareNest_Web.Models;

public sealed class CareTaskContract
{
    public Guid ContractId { get; set; }
    public DateOnly StartDate { get; set; }
    public DateOnly? EndDate { get; set; }
}

public sealed class CareTaskOccurrence
{
    public Guid Id { get; set; }
    public Guid TemplateId { get; set; }
    public Guid ContractId { get; set; }
    public string Title { get; set; } = "";
    public string? Description { get; set; }
    public DateTime ScheduledStartAtUtc { get; set; }
    public DateTime? ScheduledEndAtUtc { get; set; }
    public int Status { get; set; }
    public DateTime? CompletedAt { get; set; }
    public string? CompletionNote { get; set; }
    public List<CareTaskEvidence> Evidences { get; set; } = [];
}

public sealed class CareTaskEvidence
{
    public Guid Id { get; set; }
    public string FileName { get; set; } = "";
    public string Url { get; set; } = "";
    public int MediaType { get; set; }
}

public sealed class CareTaskPage
{
    public bool IsFamily { get; set; }
    public DateOnly Date { get; set; }
    public Guid? ContractId { get; set; }
    public List<CareTaskContract> Contracts { get; set; } = [];
    public List<CareTaskOccurrence> Items { get; set; } = [];
    public string? Error { get; set; }
}

public sealed class CareTaskForm
{
    [Required] public Guid ContractId { get; set; }
    [Required] public Guid ElderProfileId { get; set; }
    [Required, StringLength(400)] public string Title { get; set; } = "";
    [StringLength(2000)] public string? Description { get; set; }
    public int RepeatPattern { get; set; } = 1;
    [Required] public DateOnly StartDate { get; set; } = DateOnly.FromDateTime(DateTime.Today);
    [Required] public DateOnly EndDate { get; set; } = DateOnly.FromDateTime(DateTime.Today);
    public TimeOnly ScheduledStartTime { get; set; } = new(8, 0);
    public TimeOnly ScheduledEndTime { get; set; } = new(9, 0);
    public byte? DaysOfWeekMask { get; set; }
    public int[] Weekdays { get; set; } = [];
    [Range(0, 1440)] public int ReminderOffsetMinutes { get; set; }
    public List<CareTaskContract> Contracts { get; set; } = [];
    public List<CareNest_Web.Models.Family.ElderDto> Elders { get; set; } = [];
}
