namespace CareNest_API.Models;

public partial class CareTaskStatusHistory
{
    public Guid Id { get; set; }
    public Guid CareTaskOccurrenceId { get; set; }
    public byte? PreviousStatus { get; set; }
    public byte NewStatus { get; set; }
    public string ActionType { get; set; } = null!;
    public string? Note { get; set; }
    public Guid? PerformedByUserId { get; set; }
    public DateTime CreatedAt { get; set; }

    public virtual CareTaskOccurrence CareTaskOccurrence { get; set; } = null!;
    public virtual User? PerformedByUser { get; set; }
}
