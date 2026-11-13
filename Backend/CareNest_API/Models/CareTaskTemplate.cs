namespace CareNest_API.Models;

public partial class CareTaskTemplate
{
    public Guid Id { get; set; }
    public Guid ContractId { get; set; }
    public Guid ElderProfileId { get; set; }
    public string Title { get; set; } = null!;
    public string? Description { get; set; }
    public byte RepeatPattern { get; set; }
    public DateOnly StartDate { get; set; }
    public DateOnly? EndDate { get; set; }
    public TimeOnly ScheduledStartTime { get; set; }
    public TimeOnly? ScheduledEndTime { get; set; }
    public byte? DaysOfWeekMask { get; set; }
    public string TimeZoneId { get; set; } = "SE Asia Standard Time";
    public int ReminderOffsetMinutes { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
    public Guid? CreatedBy { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public Guid? UpdatedBy { get; set; }
    public bool IsDeleted { get; set; }

    public virtual Contract Contract { get; set; } = null!;
    public virtual ElderProfile ElderProfile { get; set; } = null!;
    public virtual ICollection<CareTaskOccurrence> CareTaskOccurrences { get; set; } = new List<CareTaskOccurrence>();
}
