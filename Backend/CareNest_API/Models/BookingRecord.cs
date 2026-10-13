using System;
using System.Collections.Generic;

namespace CareNest_API.Models;

public partial class BookingRecord
{
    public Guid Id { get; set; }

    public Guid CareApplicationId { get; set; }

    public Guid FamilyProfileId { get; set; }

    public Guid CaregiverProfileId { get; set; }

    public DateOnly StartDate { get; set; }

    public DateOnly? EndDate { get; set; }

    public int? ContractDuration { get; set; }

    public int Status { get; set; }

    public DateTime? FamilyConfirmedAt { get; set; }

    public DateTime? CaregiverConfirmedAt { get; set; }

    public Guid? ContractTemplateId { get; set; }

    public decimal? AgreedRate { get; set; }

    public DateTime? CaregiverDeclinedAt { get; set; }

    public string? CaregiverDeclineReason { get; set; }

    public DateTime CreatedAt { get; set; }

    public Guid? CreatedBy { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public Guid? UpdatedBy { get; set; }

    public bool IsDeleted { get; set; }

    public virtual CareApplication CareApplication { get; set; } = null!;

    public virtual CaregiverProfile CaregiverProfile { get; set; } = null!;

    public virtual ContractTemplate? ContractTemplate { get; set; }

    public virtual ICollection<Contract> Contracts { get; set; } = new List<Contract>();

    public virtual FamilyProfile FamilyProfile { get; set; } = null!;

    public virtual ICollection<Review> Reviews { get; set; } = new List<Review>();
}
