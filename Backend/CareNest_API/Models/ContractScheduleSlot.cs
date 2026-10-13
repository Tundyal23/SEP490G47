namespace CareNest_API.Models;

public partial class ContractScheduleSlot
{
    public Guid Id { get; set; }
    public Guid ContractId { get; set; }
    public int DayOfWeek { get; set; }
    public int TimeSlot { get; set; }
    public DateTime CreatedAt { get; set; }
    public Guid? CreatedBy { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public Guid? UpdatedBy { get; set; }
    public bool IsDeleted { get; set; }

    public virtual Contract Contract { get; set; } = null!;
}
