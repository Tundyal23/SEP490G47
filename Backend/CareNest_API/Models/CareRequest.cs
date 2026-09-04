using System;
using System.Collections.Generic;

namespace CareNest_API.Models;

public partial class CareRequest
{
    public Guid Id { get; set; }

    public Guid FamilyProfileId { get; set; }

    public string Title { get; set; } = null!;

    public string Description { get; set; } = null!;

    public int CareType { get; set; }

    public decimal? RateMin { get; set; }

    public decimal? RateMax { get; set; }

    public int RateType { get; set; }

    public bool RateNegotiable { get; set; }

    public int? NumberOfElders { get; set; }

    public string? Location { get; set; }

    public string? City { get; set; }

    public string? District { get; set; }

    public decimal? Latitude { get; set; }

    public decimal? Longitude { get; set; }

    public int Status { get; set; }

    public int ModerationStatus { get; set; }

    public string? ModerationNote { get; set; }

    public Guid? ModeratedBy { get; set; }

    public DateTime? ModeratedAt { get; set; }

    public DateTime? ExpiresAt { get; set; }

    public DateTime? PublishedAt { get; set; }

    public DateTime? ClosedAt { get; set; }

    public DateTime CreatedAt { get; set; }

    public Guid? CreatedBy { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public Guid? UpdatedBy { get; set; }

    public bool IsDeleted { get; set; }

    public int? MinCaregiverAge { get; set; }

    public int? MaxCaregiverAge { get; set; }

    public Guid? ElderProfileId { get; set; }

    public string? Embedding { get; set; }

    public DateTime? EmbeddingUpdatedAt { get; set; }

    public virtual ICollection<CareApplication> CareApplications { get; set; } = new List<CareApplication>();

    public virtual ICollection<CareRequirement> CareRequirements { get; set; } = new List<CareRequirement>();

    public virtual ICollection<CareScheduleRequirement> CareScheduleRequirements { get; set; } = new List<CareScheduleRequirement>();

    public virtual ElderProfile? ElderProfile { get; set; }

    public virtual FamilyProfile FamilyProfile { get; set; } = null!;

    public virtual ICollection<FavoriteCareRequest> FavoriteCareRequests { get; set; } = new List<FavoriteCareRequest>();

    public virtual User? ModeratedByNavigation { get; set; }
}
