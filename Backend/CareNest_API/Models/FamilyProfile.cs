using System;
using System.Collections.Generic;

namespace CareNest_API.Models;

public partial class FamilyProfile
{
    public Guid Id { get; set; }

    public Guid UserId { get; set; }

    public string? FamilyDescription { get; set; }

    public int? NumberOfElders { get; set; }

    public DateTime CreatedAt { get; set; }

    public Guid? CreatedBy { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public Guid? UpdatedBy { get; set; }

    public bool IsDeleted { get; set; }

    public virtual ICollection<BookingRecord> BookingRecords { get; set; } = new List<BookingRecord>();

    public virtual ICollection<CareRequest> CareRequests { get; set; } = new List<CareRequest>();

    public virtual ICollection<Consultation> Consultations { get; set; } = new List<Consultation>();

    public virtual ICollection<ContactRequest> ContactRequests { get; set; } = new List<ContactRequest>();

    public virtual ICollection<ElderProfile> ElderProfiles { get; set; } = new List<ElderProfile>();

    public virtual ICollection<FavoriteCaregiver> FavoriteCaregivers { get; set; } = new List<FavoriteCaregiver>();

    public virtual User User { get; set; } = null!;
}
