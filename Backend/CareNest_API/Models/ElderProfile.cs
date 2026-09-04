using System;
using System.Collections.Generic;

namespace CareNest_API.Models;

public partial class ElderProfile
{
    public Guid Id { get; set; }

    public Guid FamilyProfileId { get; set; }

    public string? SpecialNeeds { get; set; }

    public string? Notes { get; set; }

    public DateTime CreatedAt { get; set; }

    public Guid? CreatedBy { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public Guid? UpdatedBy { get; set; }

    public bool IsDeleted { get; set; }

    public string? Characteristic { get; set; }

    public byte? ElderCareLevel { get; set; }

    public virtual ICollection<CareRequest> CareRequests { get; set; } = new List<CareRequest>();

    public virtual FamilyProfile FamilyProfile { get; set; } = null!;
}
