namespace CareNest_API.Models;

public partial class CareTaskOccurrence
{
    public Guid Id { get; set; }
    public Guid CareTaskTemplateId { get; set; }
    public DateTime ScheduledStartAtUtc { get; set; }
    public DateTime? ScheduledEndAtUtc { get; set; }
    public byte Status { get; set; }
    public DateTime? ReminderSentAt { get; set; }
    public DateTime? CompletedAt { get; set; }
    public Guid? CompletedByUserId { get; set; }
    public string? CompletionNote { get; set; }
    public DateTime CreatedAt { get; set; }
    public Guid? CreatedBy { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public Guid? UpdatedBy { get; set; }
    public bool IsDeleted { get; set; }

    public virtual CareTaskTemplate CareTaskTemplate { get; set; } = null!;
    public virtual User? CompletedByUser { get; set; }
    public virtual User? CreatedByNavigation { get; set; }
    public virtual User? UpdatedByNavigation { get; set; }
    public virtual ICollection<CareTaskEvidence> CareTaskEvidences { get; set; } = new List<CareTaskEvidence>();
    public virtual ICollection<CareTaskStatusHistory> CareTaskStatusHistories { get; set; } = new List<CareTaskStatusHistory>();
}
