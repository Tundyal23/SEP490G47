using System;
using System.Collections.Generic;

namespace CareNest_API.Models;

public partial class CaregiverSkill
{
    public Guid Id { get; set; }

    public Guid CaregiverProfileId { get; set; }

    public Guid SkillId { get; set; }

    public int? ProficiencyLevel { get; set; }

    public DateTime CreatedAt { get; set; }

    public Guid? CreatedBy { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public Guid? UpdatedBy { get; set; }

    public bool IsDeleted { get; set; }

    public virtual CaregiverProfile CaregiverProfile { get; set; } = null!;

    public virtual Skill Skill { get; set; } = null!;
}
