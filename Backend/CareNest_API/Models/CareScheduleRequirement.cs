using System;
using System.Collections.Generic;

namespace CareNest_API.Models;

public partial class CareScheduleRequirement
{
    public Guid Id { get; set; }

    public Guid CareRequestId { get; set; }

    public int DayOfWeek { get; set; }

    public int TimeSlot { get; set; }

    public bool IsRequired { get; set; }

    public DateTime CreatedAt { get; set; }

    public Guid? CreatedBy { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public Guid? UpdatedBy { get; set; }

    public bool IsDeleted { get; set; }

    public virtual CareRequest CareRequest { get; set; } = null!;
}
