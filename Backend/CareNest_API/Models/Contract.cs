using System;
using System.Collections.Generic;

namespace CareNest_API.Models;

public partial class Contract
{
    public Guid Id { get; set; }

    public Guid BookingRecordId { get; set; }

    public Guid? ContractTemplateId { get; set; }

    public string ContractContent { get; set; } = null!;

    public string? FamilyNameSnapshot { get; set; }

    public string? CaregiverNameSnapshot { get; set; }

    public DateOnly? StartDateSnapshot { get; set; }

    public DateOnly? EndDateSnapshot { get; set; }

    public decimal? AgreedRateSnapshot { get; set; }

    public int? RateTypeSnapshot { get; set; }

    public bool SignedByFamily { get; set; }

    public bool SignedByCaregiver { get; set; }

    public DateTime? SignedAt { get; set; }

    public DateTime? FamilySignedAt { get; set; }

    public DateTime? CaregiverSignedAt { get; set; }

    public string? PdfUrl { get; set; }

    public int Status { get; set; }

    public DateTime CreatedAt { get; set; }

    public Guid? CreatedBy { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public Guid? UpdatedBy { get; set; }

    public bool IsDeleted { get; set; }

    public virtual BookingRecord BookingRecord { get; set; } = null!;

    public virtual ContractTemplate? ContractTemplate { get; set; }

    public virtual ICollection<ContractScheduleSlot> ContractScheduleSlots { get; set; } = new List<ContractScheduleSlot>();

}
