using System;
using System.Collections.Generic;

namespace CareNest_API.Models;

public partial class ContactRequest
{
    public Guid Id { get; set; }

    public Guid FamilyProfileId { get; set; }

    public Guid CaregiverProfileId { get; set; }

    public string? Message { get; set; }

    public int Status { get; set; }

    public string? ResponseMessage { get; set; }

    public DateTime? RespondedAt { get; set; }

    public DateTime CreatedAt { get; set; }

    public Guid? CreatedBy { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public Guid? UpdatedBy { get; set; }

    public bool IsDeleted { get; set; }

    public virtual CaregiverProfile CaregiverProfile { get; set; } = null!;

    public virtual FamilyProfile FamilyProfile { get; set; } = null!;
}
