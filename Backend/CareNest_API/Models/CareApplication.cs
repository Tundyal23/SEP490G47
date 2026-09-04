using System;
using System.Collections.Generic;

namespace CareNest_API.Models;

public partial class CareApplication
{
    public Guid Id { get; set; }

    public Guid CareRequestId { get; set; }

    public Guid CaregiverProfileId { get; set; }

    public int Status { get; set; }

    public string? RejectionReason { get; set; }

    public DateTime? ReviewedAt { get; set; }

    public DateTime? WithdrawnAt { get; set; }

    public DateTime CreatedAt { get; set; }

    public Guid? CreatedBy { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public Guid? UpdatedBy { get; set; }

    public bool IsDeleted { get; set; }

    public virtual ICollection<BookingRecord> BookingRecords { get; set; } = new List<BookingRecord>();

    public virtual CareRequest CareRequest { get; set; } = null!;

    public virtual CaregiverProfile CaregiverProfile { get; set; } = null!;

    public virtual ICollection<Consultation> Consultations { get; set; } = new List<Consultation>();
}
