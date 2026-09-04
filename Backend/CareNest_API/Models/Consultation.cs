using System;
using System.Collections.Generic;

namespace CareNest_API.Models;

public partial class Consultation
{
    public Guid Id { get; set; }

    public Guid CareApplicationId { get; set; }

    public Guid FamilyProfileId { get; set; }

    public Guid CaregiverProfileId { get; set; }

    public DateTime ScheduledAt { get; set; }

    public string? MeetingLink { get; set; }

    public int Status { get; set; }

    public string? Notes { get; set; }

    public DateTime CreatedAt { get; set; }

    public Guid? CreatedBy { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public Guid? UpdatedBy { get; set; }

    public bool IsDeleted { get; set; }

    public virtual CareApplication CareApplication { get; set; } = null!;

    public virtual CaregiverProfile CaregiverProfile { get; set; } = null!;

    public virtual FamilyProfile FamilyProfile { get; set; } = null!;
}
